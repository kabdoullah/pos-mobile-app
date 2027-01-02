import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../../catalog/presentation/pages/barcode_scanner_page.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../../../catalog/presentation/widgets/product_thumbnail.dart';
import '../../../catalog/presentation/widgets/scanner_torch_button.dart';
import '../../domain/entities/cart_item.dart';
import '../providers/cart_provider.dart';
import '../providers/scan_provider.dart';
import '../widgets/sale_cart_bar.dart';
import '../widgets/sale_scanner_panel.dart';
import '../widgets/sale_toast.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';

/// Sortie du scanner vers l'écran Vendre.
enum SaleScannerExit {
  /// Ouvrir l'écran Encaisser.
  checkout,

  /// Caméra refusée : saisir le code dans la recherche.
  manualEntry,
}

/// Scanner de vente plein écran : scan en continu (vibration + toast à chaque
/// article), liste des articles scannés et « Encaisser » sans revenir au
/// catalogue. Le panier est le même que celui de l'écran Vendre.
class SaleScannerPage extends ConsumerStatefulWidget {
  /// Crée le scanner de vente.
  const SaleScannerPage({super.key});

  @override
  ConsumerState<SaleScannerPage> createState() => _SaleScannerPageState();
}

class _SaleScannerPageState extends ConsumerState<SaleScannerPage> {
  late final MobileScannerController _scanner;
  bool _isPermissionGranted = false;
  bool _isCheckingPermission = true;
  bool _isCameraPaused = false;

  SaleToastData? _toast;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _scanner = createRetailScannerController();
    unawaited(_checkPermission());
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    unawaited(_scanner.dispose());
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.request();
    if (!mounted) return;
    setState(() {
      _isPermissionGranted = status.isGranted;
      _isCheckingPermission = false;
    });
  }

  /// Démonte la caméra pendant [action] (page empilée) : pas de scan en
  /// arrière-plan, caméra libérée.
  Future<T?> _withCameraPaused<T>(Future<T?> Function() action) async {
    setState(() => _isCameraPaused = true);
    try {
      return await action();
    } finally {
      if (mounted) setState(() => _isCameraPaused = false);
    }
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    final rawValue = capture.barcodes.firstOrNull?.rawValue;
    if (rawValue == null || !mounted) return;
    // Normalise avant le scan et avant de passer au formulaire produit.
    final code = rawValue.trim().replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    if (code.isEmpty) return;

    final outcome = await ref.read(scanControllerProvider.notifier).scan(code);
    if (!mounted) return;

    switch (outcome.result) {
      case ScanResult.cooldown:
        return;
      case ScanResult.added:
      case ScanResult.quantityIncremented:
        unawaited(HapticFeedback.mediumImpact());
        _showToast(
          SaleToastData(
            message: '${outcome.product?.name ?? 'Produit'} ajouté',
          ),
        );
      case ScanResult.stockExceeded:
        _showStockExceeded(outcome.product?.currentStock);
      case ScanResult.notFound:
        final canCreate = ref
            .read(permissionsProvider)
            .can(AppPermission.catalogEdit);
        _showToast(
          SaleToastData(
            message: 'Code $code introuvable',
            actionLabel: canCreate ? 'Créer' : null,
            onAction: canCreate
                ? () => _withCameraPaused(
                    () => context.push(Routes.productNew, extra: code),
                  )
                : null,
          ),
          duration: const Duration(seconds: 5),
        );
    }
  }

  void _showToast(
    SaleToastData toast, {
    Duration duration = const Duration(milliseconds: 1400),
  }) {
    _toastTimer?.cancel();
    setState(() => _toast = toast);
    _toastTimer = Timer(duration, _dismissToast);
  }

  void _dismissToast() {
    _toastTimer?.cancel();
    if (mounted && _toast != null) setState(() => _toast = null);
  }

  void _showStockExceeded(int? stock) {
    unawaited(HapticFeedback.heavyImpact());
    _showToast(
      SaleToastData(message: stockExceededMessage(stock)),
      duration: const Duration(milliseconds: 2600),
    );
  }

  /// « + » d'un article scanné : jamais au-delà du stock.
  void _increase(CartItem item) {
    final stock =
        ref.read(productProvider(item.productId)).value?.currentStock ??
        item.availableStock;
    if (stock != null && item.quantity >= stock) {
      _showStockExceeded(stock);
      return;
    }
    ref
        .read(cartProvider.notifier)
        .updateQuantity(item.productId, item.quantity + 1);
  }

  /// « − » d'un article scanné ; à 1, retire la ligne et propose de l'annuler.
  void _decrease(CartItem item) {
    final cart = ref.read(cartProvider.notifier);
    if (item.quantity > 1) {
      cart.updateQuantity(item.productId, item.quantity - 1);
      return;
    }
    final index = ref
        .read(cartProvider)
        .items
        .indexWhere((line) => line.productId == item.productId);
    if (index < 0) return;
    cart.removeItem(item.productId);
    _showToast(
      SaleToastData(
        message: '${item.productName} retiré du panier',
        actionLabel: 'Annuler',
        showDismiss: false,
        onAction: () => cart.restoreItem(item, index),
      ),
      duration: const Duration(seconds: 4),
    );
  }

  void _enterCode() => context.pop(SaleScannerExit.manualEntry);

  @override
  Widget build(BuildContext context) {
    // Garde le contrôleur auto-dispose en vie : utilisé via ref.read pendant
    // des awaits.
    ref.watch(scanControllerProvider);
    final cart = ref.watch(cartProvider);
    final isBlocked = !_isCheckingPermission && !_isPermissionGranted;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Scanner'),
        actions: [
          if (_isPermissionGranted) ScannerTorchButton(controller: _scanner),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: isBlocked
          ? EmptyState(
              icon: AppIcons.camera,
              title: 'La caméra est bloquée',
              message:
                  'Autorisez l’accès à la caméra pour scanner les '
                  'codes-barres. Vous pouvez aussi taper le code.',
              actionLabel: 'Autoriser la caméra',
              onAction: openAppSettings,
              moreActions: [
                SecondaryButton(
                  label: 'Saisir le code à la main',
                  onPressed: _enterCode,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide =
                          constraints.maxWidth >= ResponsiveBreakpoints.medium;
                      final camera = Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          isWide ? AppSpacing.s12 : 0,
                        ),
                        child: SaleScannerPanel(
                          controller: _scanner,
                          isActive: !_isCameraPaused,
                          isCheckingPermission: _isCheckingPermission,
                          onDetect: _onBarcodeDetected,
                        ),
                      );
                      return Flex(
                        direction: isWide ? Axis.horizontal : Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isWide)
                            Expanded(child: camera)
                          else
                            // Petit écran : la liste garde sa moitié.
                            SizedBox(
                              height: math.min(
                                saleScannerPanelHeight,
                                constraints.maxHeight / 2,
                              ),
                              child: camera,
                            ),
                          Expanded(child: _scannedItems(cart)),
                        ],
                      );
                    },
                  ),
                ),
                if (!cart.isEmpty)
                  SaleCartBar(
                    units: cart.unitCount,
                    total: cart.total,
                    isRegisterClosed: false,
                    onCheckout: () => context.pop(SaleScannerExit.checkout),
                    onOpenRegister: () {},
                  )
                else
                  SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ],
            ),
    );
  }

  Widget _scannedItems(CartState cart) {
    final colors = AppColors.of(context);
    // Dernier scanné en tête.
    final items = cart.items.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.s12,
            AppSpacing.md,
            0,
          ),
          child: SectionHeader(
            'Scannés',
            actionLabel: 'Saisir le code',
            onAction: _enterCode,
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          'Les articles scannés s’ajoutent ici.',
                          style: AppTypography.body.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) => _ScannedRow(
                          key: ValueKey(items[index].productId),
                          item: items[index],
                          onIncrease: () => _increase(items[index]),
                          onDecrease: () => _decrease(items[index]),
                        ),
                      ),
              ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.s12,
                child: SaleToast(data: _toast, onDismiss: _dismissToast),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Article scanné : image, nom, prix unitaire, −, la quantité et +.
class _ScannedRow extends StatelessWidget {
  const _ScannedRow({
    required this.item,
    required this.onIncrease,
    required this.onDecrease,
    super.key,
  });

  final CartItem item;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          spacing: AppSpacing.s12,
          children: [
            ProductThumbnailById(productId: item.productId, size: 44),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    keepMeasureTogether(item.productName),
                    style: AppTypography.bodyStrong.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    formatFcfa(item.unitPrice),
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textSecondary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
            QuantityStepper(
              quantity: item.quantity,
              removeTooltip: 'Retirer ${item.productName}',
              onDecrease: onDecrease,
              onIncrease: onIncrease,
            ),
          ],
        ),
      ),
    );
  }
}
