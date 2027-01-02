import 'dart:async';
import 'dart:io';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/repositories/bluetooth_refusal_repository.dart';
import '../../domain/repositories/printer_repository.dart';
import '../../providers/printing_di_providers.dart';
import '../providers/printer_provider.dart';

/// Imprimante thermique Bluetooth : autorisation, liste des imprimantes
/// appairées au téléphone, connexion, ticket de test.
///
/// L'appairage se fait dans les réglages du téléphone : la page l'explique et
/// y mène.
class BluetoothSetupPage extends ConsumerStatefulWidget {
  /// Crée une [BluetoothSetupPage].
  const BluetoothSetupPage({this.isPanel = false, super.key});

  /// Affichée à droite des Paramètres (tablette).
  final bool isPanel;

  @override
  ConsumerState<BluetoothSetupPage> createState() => _BluetoothSetupPageState();
}

class _BluetoothSetupPageState extends ConsumerState<BluetoothSetupPage>
    with WidgetsBindingObserver {
  bool _hasPermission = false;
  bool _checkingPermission = true;

  /// Dernier refus du commerçant ; null si rien n'a encore été demandé.
  BluetoothRefusal? _refusal;

  /// Demande système affichée : sa réponse prime sur la relecture au retour.
  bool _requesting = false;
  List<BluetoothInfo> _pairedDevices = [];
  bool _isLoading = false;

  /// Appareil en cours de connexion : l'indicateur n'est que sur sa ligne.
  String? _connectingMac;

  /// Dernier appareil dont la connexion a échoué, et s'il est l'imprimante
  /// enregistrée (la seule que l'on peut oublier).
  ({BluetoothInfo device, bool isSaved})? _failed;

  bool _testing = false;

  /// Ticket de test sorti : le lien Bluetooth est rendu après chaque
  /// impression, l'imprimante n'est donc plus « connectée ».
  bool _hasTested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPermissions());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Retour des réglages du téléphone : l'autorisation a pu y être donnée.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_hasPermission && !_requesting) {
      unawaited(_checkPermissions());
    }
  }

  // BLUETOOTH_CONNECT n'existe que sur Android 12+ : sur iOS, permission_handler
  // la renvoie « refusée définitivement » sans jamais afficher la demande
  // système. iOS passe par l'autorisation CoreBluetooth.
  Permission get _bluetoothPermission =>
      Platform.isIOS ? Permission.bluetooth : Permission.bluetoothConnect;

  Future<void> _checkPermissions() async {
    final refusals = ref.read(bluetoothRefusalRepositoryProvider);
    final status = await _bluetoothPermission.status;
    final stored = await refusals.read();
    if (!mounted || _requesting) return;
    await _applyPermission(
      granted: status.isGranted,
      // Android répond « refusé » même si rien n'a été demandé : seul un
      // refus mémorisé compte. iOS signale lui-même le refus définitif.
      // `_refusal` d'abord : la réponse à une demande qui vient de se fermer
      // n'est peut-être pas encore écrite.
      refusal: status.isPermanentlyDenied
          ? BluetoothRefusal.blocked
          : _refusal ?? stored,
    );
  }

  /// Affiche l'état de l'autorisation et le mémorise. Accordée : le refus est
  /// oublié (un retrait dans les réglages n'est pas un refus) et les
  /// imprimantes sont listées.
  Future<void> _applyPermission({
    required bool granted,
    required BluetoothRefusal? refusal,
  }) async {
    final kept = granted ? null : refusal;
    setState(() {
      _hasPermission = granted;
      _refusal = kept;
      _checkingPermission = false;
    });
    await ref.read(bluetoothRefusalRepositoryProvider).save(kept);
    if (granted && mounted) await _loadDevices();
  }

  Future<void> _requestPermission() async {
    if (_requesting) return;
    _requesting = true;
    final PermissionStatus result;
    try {
      result = await _bluetoothPermission.request();
    } finally {
      _requesting = false;
    }
    if (!mounted) return;
    await _applyPermission(
      granted: result.isGranted,
      refusal: result.isPermanentlyDenied
          ? BluetoothRefusal.blocked
          : BluetoothRefusal.denied,
    );
  }

  Future<void> _loadDevices() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      // Note : BluetoothInfo.macAdress contient une faute de frappe (un seul «
      // d ») dans print_bluetooth_thermal v1.2.x
      final devices = await ref
          .read(printerRepositoryProvider)
          .getPairedDevices();
      if (mounted) setState(() => _pairedDevices = devices);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible de lister les imprimantes. Vérifiez que le '
              'Bluetooth est activé.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _connectToDevice(BluetoothInfo device) async {
    if (ref.read(printerProvider) is PrinterConnecting) return;

    setState(() {
      _connectingMac = device.macAdress;
      _hasTested = false;
    });

    // Note : BluetoothInfo.macAdress (un seul « d »)
    await ref
        .read(printerProvider.notifier)
        .connect(device.macAdress, device.name);

    if (!mounted) return;
    final hasFailed = ref.read(printerProvider) is PrinterError;
    final saved = hasFailed
        ? await ref.read(savedPrinterRepositoryProvider).read()
        : null;
    if (!mounted) return;
    setState(() {
      _connectingMac = null;
      _failed = hasFailed
          ? (device: device, isSaved: saved?.mac == device.macAdress)
          : null;
    });
  }

  Future<void> _printTest() async {
    setState(() => _testing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(printerProvider.notifier).printTest();
      if (mounted) setState(() => _hasTested = true);
    } on PrintException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.userMessage)));
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _forget(String name) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Oublier $name ?',
      message:
          'Vous devrez choisir à nouveau une imprimante pour imprimer vos '
          'reçus.',
      confirmLabel: 'Oublier',
      isDangerous: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(printerProvider.notifier).forget();
    if (mounted) {
      setState(() {
        _failed = null;
        _hasTested = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final margin = ShellPage.marginOf(context, isPanel: widget.isPanel);
    final printer = ref.watch(printerProvider);
    final failed = _failed;
    // Autorisation, aucune imprimante : un seul message, centré.
    final message = _checkingPermission ? null : _message(printer);
    // Imprimante à l'écran : la liste, plus bas, n'est pas le sujet.
    final isChoosing = _ready(printer) == null && failed == null;
    return ShellPage(
      branch: ShellBranch.settings,
      title: 'Imprimante',
      isPanel: widget.isPanel,
      actions: [
        if (!_checkingPermission && _hasPermission && isChoosing)
          TextButton(
            onPressed: _isLoading ? null : _loadDevices,
            child: const Text('Actualiser'),
          ),
      ],
      body: _checkingPermission
          ? const Center(child: AppLoadingIndicator())
          : message ??
                ListView(
                  padding: EdgeInsets.fromLTRB(
                    margin,
                    0,
                    margin,
                    AppSpacing.lg,
                  ),
                  children: switch (_ready(printer)) {
                    (:final mac, :final name) => _readyView(mac, name, printer),
                    null when failed != null => _failedView(failed),
                    null => _listView(printer),
                  },
                ),
    );
  }

  /// Imprimante prête : connectée, ou test imprimé à l'instant.
  ({String mac, String name})? _ready(PrinterState printer) =>
      switch (printer) {
        PrinterConnected(:final mac, :final name) => (mac: mac, name: name),
        PrinterDisconnected(savedMac: final mac?, savedName: final name?)
            when _hasTested =>
          (mac: mac, name: name),
        // Reconnexion du test suivant : l'écran ne change pas entre-temps.
        PrinterConnecting() when _testing && _lastReady != null => _lastReady,
        _ => null,
      };

  /// Dernière imprimante prête, gardée affichée pendant un test.
  ({String mac, String name})? _lastReady;

  Widget? _message(PrinterState printer) {
    if (!_hasPermission) {
      final device = context.isTablet ? 'Votre tablette' : 'Votre téléphone';
      return switch (_refusal) {
        null => EmptyState(
          icon: AppIcons.bluetooth,
          title: 'Connectez votre imprimante',
          message:
              'Ma Caisse utilise le Bluetooth pour parler à l’imprimante. '
              '$device va vous demander l’autorisation.',
          actionLabel: 'Autoriser le Bluetooth',
          onAction: _requestPermission,
        ),
        BluetoothRefusal.denied => EmptyState(
          icon: AppIcons.bluetooth,
          title: 'Accès Bluetooth refusé',
          message:
              'Ma Caisse a besoin du Bluetooth pour parler à l’imprimante.',
          actionLabel: 'Réessayer',
          onAction: _requestPermission,
        ),
        BluetoothRefusal.blocked => EmptyState(
          icon: AppIcons.bluetooth,
          title: 'Accès Bluetooth bloqué',
          message:
              'Pour imprimer, autorisez le Bluetooth pour Ma Caisse dans les '
              'réglages ${_ofDevice()}, puis revenez ici.',
          actionLabel: 'Ouvrir les réglages',
          onAction: AppSettings.openAppSettings,
        ),
      };
    }
    final hasSaved = switch (printer) {
      PrinterDisconnected(:final savedName) => savedName != null,
      _ => true,
    };
    if (_pairedDevices.isNotEmpty || hasSaved) return null;
    if (_isLoading) return const Center(child: AppLoadingIndicator());
    return EmptyState(
      icon: AppIcons.printer,
      title: 'Aucune imprimante appairée',
      message: Platform.isIOS
          ? 'Allumez l’imprimante Bluetooth et placez-la près '
                '${_ofDevice()}, puis actualisez.'
          : 'Allumez l’imprimante, puis appairez-la dans les réglages '
                'Bluetooth ${_ofDevice()}. Revenez ensuite ici.',
      actionLabel: 'Ouvrir les réglages Bluetooth',
      actionIcon: AppIcons.bluetooth,
      onAction: _openBluetoothSettings,
    );
  }

  String _ofDevice() => context.isTablet ? 'de la tablette' : 'du téléphone';

  Future<void> _openBluetoothSettings() =>
      AppSettings.openAppSettings(type: AppSettingsType.bluetooth);

  List<Widget> _readyView(String mac, String name, PrinterState printer) {
    _lastReady = (mac: mac, name: name);
    final isConnected = printer is PrinterConnected;
    return [
      NoticeBanner(
        tone: StatusTone.success,
        title: isConnected ? '$name est connectée' : 'Ticket de test imprimé',
        message: 'Vos reçus partiront sur cette imprimante.',
      ),
      const SizedBox(height: 14),
      _PrinterRow(
        name: name,
        status: isConnected ? 'Connectée' : 'Enregistrée',
      ),
      const SizedBox(height: 14),
      PrimaryButton(
        label: 'Imprimer un test',
        loadingLabel: 'Impression…',
        icon: AppIcons.printer,
        height: 58,
        isLoading: _testing,
        onPressed: _printTest,
      ),
      const SizedBox(height: 14),
      _forgetLink(name),
      ..._otherPrinters(mac),
    ];
  }

  List<Widget> _failedView(({BluetoothInfo device, bool isSaved}) failed) {
    final device = failed.device;
    return [
      const NoticeBanner(
        tone: StatusTone.error,
        title: 'Connexion échouée',
        message:
            'Vérifiez qu’elle est allumée, chargée et à moins de quelques '
            'mètres.',
      ),
      const SizedBox(height: 14),
      _PrinterRow(
        name: device.name,
        status: failed.isSaved
            ? 'Enregistrée, non connectée'
            : 'Appairée, non connectée',
      ),
      const SizedBox(height: 14),
      PrimaryButton(
        label: 'Réessayer',
        loadingLabel: 'Connexion…',
        icon: AppIcons.arrowsClockwise,
        height: 58,
        isLoading: _connectingMac == device.macAdress,
        onPressed: () => unawaited(_connectToDevice(device)),
      ),
      const SizedBox(height: 14),
      Text(
        'Vous pouvez continuer à vendre : le reçu pourra être imprimé plus '
        'tard.',
        style: AppTypography.body.copyWith(
          color: AppColors.of(context).textSecondary,
        ),
      ),
      const SizedBox(height: 14),
      if (failed.isSaved)
        _forgetLink(device.name)
      else
        TextButton(
          onPressed: () => setState(() => _failed = null),
          child: const Text('Choisir une autre imprimante'),
        ),
      ..._otherPrinters(device.macAdress),
    ];
  }

  /// Les autres imprimantes restent à portée quand l'une d'elles occupe
  /// l'écran.
  List<Widget> _otherPrinters(String shownMac) {
    final others = _pairedDevices.where((d) => d.macAdress != shownMac);
    if (others.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpacing.sm),
      const SectionHeader('Autres imprimantes'),
      for (final device in others)
        _deviceRow(device, 'Appairée, non connectée'),
    ];
  }

  List<Widget> _listView(PrinterState printer) {
    final (savedMac, savedName) = switch (printer) {
      PrinterDisconnected(:final savedMac, :final savedName) => (
        savedMac,
        savedName,
      ),
      _ => (null, null),
    };
    final isSavedListed = _pairedDevices.any((d) => d.macAdress == savedMac);
    final steps = [
      'Allumez-la et approchez-la ${_ofDevice()}.',
      'Appairez-la dans les réglages Bluetooth.',
      'Revenez ici et touchez « Actualiser ».',
    ];
    return [
      SectionHeader(
        context.isTablet
            ? 'Imprimantes appairées à la tablette'
            : 'Imprimantes appairées au téléphone',
      ),
      // Imprimante enregistrée mais absente de la liste (iPhone, appairage
      // retiré) : on peut encore la tester ou l'oublier.
      if (savedName != null && !isSavedListed)
        _PrinterRow(
          name: savedName,
          status: 'Enregistrée, non connectée',
          action: _SmallKey(
            label: 'Tester',
            isLoading: _testing,
            onPressed: _printTest,
          ),
        ),
      for (final device in _pairedDevices)
        _deviceRow(
          device,
          device.macAdress == savedMac
              ? 'Enregistrée, non connectée'
              : 'Appairée, non connectée',
        ),
      if (savedName != null) ...[
        const SizedBox(height: AppSpacing.sm),
        _forgetLink(savedName),
      ],
      const SizedBox(height: AppSpacing.md),
      const SectionHeader('Votre imprimante n’apparaît pas ?'),
      for (final (index, step) in steps.indexed)
        _Step(number: index + 1, text: step),
      const SizedBox(height: AppSpacing.md),
      SecondaryButton(
        label: 'Ouvrir les réglages Bluetooth',
        icon: AppIcons.bluetooth,
        height: 54,
        onPressed: _openBluetoothSettings,
      ),
    ];
  }

  Widget _deviceRow(BluetoothInfo device, String status) => _PrinterRow(
    name: device.name,
    status: status,
    action: _SmallKey(
      label: 'Connecter',
      isLoading: _connectingMac == device.macAdress,
      onPressed: _connectingMac != null || _testing
          ? null
          : () => unawaited(_connectToDevice(device)),
    ),
  );

  Widget _forgetLink(String name) => TextButton(
    style: TextButton.styleFrom(foregroundColor: AppColors.of(context).error),
    onPressed: _testing || _connectingMac != null ? null : () => _forget(name),
    child: const Text('Oublier cette imprimante'),
  );
}

/// Une imprimante : nom, état, et au besoin une touche à droite.
class _PrinterRow extends StatelessWidget {
  const _PrinterRow({required this.name, required this.status, this.action});

  final String name;
  final String status;
  final Widget? action;

  @override
  Widget build(BuildContext context) => IconRow(
    leading: const IconTile(AppIcons.printer, size: 44),
    title: name,
    subtitle: status,
    // Seule imprimante à l'écran : ni touche, ni trait sous elle.
    minHeight: action == null ? 64 : 72,
    hasDivider: action != null,
    isStacked: context.hasLargeText,
    trailing: action,
  );
}

/// Petite touche principale, au bout d'une ligne.
class _SmallKey extends StatelessWidget {
  const _SmallKey({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final onTap = isLoading ? null : onPressed;
    return Semantics(
      // Le mot disparaît derrière l'indicateur : il reste lu.
      label: isLoading ? '$label, en cours' : null,
      child: KeySurface(
        tone: KeyTone.primary,
        minHeight: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        onTap: onTap,
        child: isLoading
            ? AppLoadingIndicator.small(color: colors.textSecondary)
            : Text(
                label,
                style: AppTypography.actionLabel.copyWith(
                  fontSize: 16,
                  color: onTap == null ? colors.textSecondary : colors.onAction,
                ),
              ),
      ),
    );
  }
}

/// Étape numérotée d'une explication.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          spacing: AppSpacing.s12,
          children: [
            Container(
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.actionSubtle,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$number',
                style: AppTypography.weight(
                  AppTypography.label,
                  800,
                ).copyWith(color: colors.textPrimary),
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: AppTypography.weight(
                  AppTypography.body,
                  600,
                ).copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
