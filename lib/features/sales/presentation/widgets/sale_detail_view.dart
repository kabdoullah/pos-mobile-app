import 'dart:async';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/widgets/require_permission.dart';
import '../../../members/providers/receipt_seller_provider.dart';
import '../../../returns/presentation/widgets/sale_returns_section.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/margin_summary.dart';
import '../../domain/entities/payment_method_label.dart';
import '../../domain/entities/sale.dart';
import '../providers/sales_providers.dart';
import '../receipt_pdf.dart';
import 'print_receipt_button.dart';
import 'sale_step_layout.dart';
import 'whatsapp_receipt_sheet.dart';

/// Titre d'une vente. Le numéro 0 veut dire « pas encore attribué » : il n'est
/// jamais affiché.
String saleTitle(Sale sale) =>
    sale.receiptNumber > 0 ? 'Vente n° ${sale.receiptNumber}' : 'Vente';

/// Détail d'une vente : montant, articles, paiement, reçu, retours et marge ;
/// « Retourner des articles » reste fixé en bas (A-11).
class SaleDetailView extends ConsumerStatefulWidget {
  /// Crée le détail de [sale].
  const SaleDetailView({
    required this.sale,
    this.layout = SaleStepLayout.page,
    this.onReturn,
    super.key,
  });

  /// Vente affichée, à jour.
  final Sale sale;

  /// Place disponible ; hors [SaleStepLayout.page], le titre est ici.
  final SaleStepLayout layout;

  /// Ouvre le retour à la place du détail ; `null` = dans une page.
  final VoidCallback? onReturn;

  @override
  ConsumerState<SaleDetailView> createState() => _SaleDetailViewState();
}

class _SaleDetailViewState extends ConsumerState<SaleDetailView> {
  bool _isLoadingPdf = false;

  Sale get _sale => widget.sale;

  Future<void> _sharePdf() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoadingPdf = true);
    try {
      await shareSaleReceiptPdf(ref, _sale);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorToFrench(e))));
    } finally {
      if (mounted) setState(() => _isLoadingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(saleItemsProvider(_sale.id)).value;
    final isOwnOnly = ref.watch(salesScopeProvider) != null;
    final seller = isOwnOnly
        ? ref.watch(receiptSellerNameProvider(_sale.performedByMemberId)).value
        : null;
    final layout = widget.layout;
    final margin = layout == SaleStepLayout.panel
        ? AppSpacing.s20
        : AppSpacing.md;
    final gap = SizedBox(
      height: switch (layout) {
        SaleStepLayout.page => AppSpacing.md,
        SaleStepLayout.compact => 10,
        SaleStepLayout.panel => AppSpacing.s12,
      },
    );

    return TourLauncher(
      tour: Tour.saleDetail,
      branch: ShellBranch.salesHistory,
      isReady: items != null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (layout != SaleStepLayout.page)
            PanelHeader(
              title: saleTitle(_sale),
              isCompact: layout == SaleStepLayout.compact,
              actions: [PrintReceiptButton(sale: _sale)],
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
              children: [
                _Summary(sale: _sale),
                gap,
                ..._lines(items),
                const DashedRule(),
                ..._totals(),
                if (seller != null)
                  DefinitionRow(label: 'Vendeur', value: seller),
                gap,
                ..._receiptActions(items),
                SaleReturnsSection(sale: _sale),
                // Coût d'achat et marge : pas pour qui ne voit que ses ventes.
                if (items != null &&
                    items.any((item) => item.purchaseUnitPrice != null))
                  RequirePermission(
                    permission: AppPermission.salesViewAll,
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: _InternalInfo(sale: _sale, items: items),
                    ),
                  ),
              ],
            ),
          ),
          ReturnArticlesBar(
            sale: _sale,
            margin: margin,
            isCompact: layout == SaleStepLayout.compact,
            onReturn: widget.onReturn,
          ),
        ],
      ),
    );
  }

  List<Widget> _lines(List<CartItem>? items) {
    if (items == null) return const [SkeletonBox(height: 68)];
    if (items.isEmpty) {
      return const [
        NoticeBanner(
          message:
              'Le détail des articles n’est pas disponible sur cet appareil '
              '(vente enregistrée ailleurs).',
        ),
        SizedBox(height: AppSpacing.sm),
      ];
    }
    return [
      for (final item in items) ...[
        DefinitionRow(
          label: '${keepMeasureTogether(item.productName)}, ${item.quantity}',
          value: formatAmount(item.grossTotal),
          semanticsLabel:
              '${item.quantity} × ${item.productName} : '
              '${formatFcfa(item.grossTotal)}',
        ),
        if (item.discountAmount > Decimal.zero)
          DefinitionRow(
            label: 'Réduction',
            value: '− ${formatAmount(item.discountAmount)}',
          ),
      ],
    ];
  }

  /// Remise, puis ce qui a été payé. Le montant reçu et la monnaie rendue ne
  /// sont pas enregistrés (A-09) : on dit seulement le moyen de paiement.
  List<Widget> _totals() {
    final mobileMoney = _sale.mobileMoneyAmount;
    final isSplit =
        _sale.paymentMethod == PaymentMethod.mixed && mobileMoney != null;
    final cash = _sale.totalAmount - (mobileMoney ?? Decimal.zero);
    return [
      if (_sale.discountAmount > Decimal.zero) ...[
        DefinitionRow(
          label: 'Sous-total',
          value: formatAmount(_sale.subtotalAmount),
        ),
        DefinitionRow(
          label: 'Remise',
          value: '− ${formatAmount(_sale.discountAmount)}',
        ),
      ],
      if (isSplit) ...[
        if (cash > Decimal.zero)
          DefinitionRow(label: 'Espèces', value: formatAmount(cash)),
        DefinitionRow(label: 'Mobile money', value: formatAmount(mobileMoney)),
      ] else
        DefinitionRow(label: 'Paiement', value: _sale.paymentMethod.label),
    ];
  }

  /// PDF et WhatsApp côte à côte. Le PDF est généré par le serveur : il faut
  /// le réseau et une vente déjà numérotée. WhatsApp marche sans les deux.
  List<Widget> _receiptActions(List<CartItem>? items) {
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final isSynced = _sale.receiptNumber > 0;
    final pdf = SecondaryButton(
      label: 'Reçu PDF',
      icon: AppIcons.fileText,
      height: 54,
      isLoading: _isLoadingPdf,
      onPressed: isSynced && isOnline ? _sharePdf : null,
    );
    final whatsApp = SecondaryButton(
      label: 'WhatsApp',
      icon: AppIcons.whatsappLogo,
      height: 54,
      onPressed: () => unawaited(
        showWhatsAppReceiptSheet(context, sale: _sale, items: items),
      ),
    );
    return [
      if (context.hasLargeText) ...[
        pdf,
        const SizedBox(height: AppSpacing.sm),
        whatsApp,
      ] else
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(child: pdf),
            Expanded(child: whatsApp),
          ],
        ),
      if (!isSynced || !isOnline)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Text(
            isOnline
                ? 'Le reçu PDF sera disponible une fois la vente synchronisée.'
                : 'Le reçu PDF sera disponible au retour de la connexion.',
            style: AppTypography.metaRegular.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ),
    ];
  }
}

/// Date, montant en grand et où en est l'envoi au serveur.
class _Summary extends StatelessWidget {
  const _Summary({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isSynced = sale.receiptNumber > 0;
    final color = isSynced ? colors.success : colors.warning;
    final isThisYear = sale.createdAt.year == clock.now().year;
    final date = toBeginningOfSentenceCase(
      DateFormat(
        isThisYear ? 'EEEE d MMMM, HH:mm' : 'EEEE d MMMM yyyy, HH:mm',
        'fr_FR',
      ).format(sale.createdAt),
      'fr_FR',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          date,
          style: AppTypography.metaRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.s12,
          children: [
            // Trop étroit : le montant rétrécit, il n'est jamais coupé.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                amountSpan(
                  sale.totalAmount,
                  AppTypography.figureHero.copyWith(
                    fontSize: 44,
                    height: 1.1,
                    color: colors.textPrimary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
                maxLines: 1,
                softWrap: false,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(
                    isSynced ? AppIcons.cloudCheck : AppIcons.clock,
                    size: 20,
                    color: color,
                  ),
                  Flexible(
                    child: Text(
                      isSynced ? 'Synchronisée' : 'En attente de synchro',
                      style: AppTypography.weight(
                        AppTypography.meta,
                        700,
                      ).copyWith(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Coût d'achat et marge de la vente : donnée interne au commerçant, jamais
/// imprimée ni montrée au client (ADR-0009). Valeurs figées à la vente, jamais
/// relues depuis le produit actuel.
class _InternalInfo extends StatelessWidget {
  const _InternalInfo({required this.sale, required this.items});

  final Sale sale;
  final List<CartItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final note = AppTypography.metaRegular.copyWith(
      color: colors.textSecondary,
    );
    final summary = MarginSummary.fromSales([(sale: sale, items: items)]);
    final isLoss = summary.margin < Decimal.zero;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, AppSpacing.xs, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader('Infos internes'),
            Text('Jamais visibles du client.', style: note),
            DefinitionRow(
              label: 'Coût d’achat',
              value: formatAmount(summary.cost),
            ),
            DefinitionRow(
              label: 'Marge brute',
              value: isLoss
                  ? '− ${formatAmount(summary.margin.abs())}'
                  : '+ ${formatAmount(summary.margin)}',
              valueColor: isLoss ? colors.error : colors.success,
            ),
            if (summary.hasUnknownCost)
              Text(
                'Articles sans prix d’achat exclus de la marge.',
                style: note,
              ),
          ],
        ),
      ),
    );
  }
}
