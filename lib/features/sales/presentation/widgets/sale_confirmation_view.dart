import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/sync/sync_orchestrator.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/providers/store_provider.dart';
import '../../../printing/domain/repositories/printer_repository.dart';
import '../../../printing/presentation/providers/printer_provider.dart';
import '../../domain/entities/payment_method_label.dart';
import '../../domain/entities/sale.dart';
import '../providers/sales_providers.dart';
import '../receipt_pdf.dart';
import 'confirmation_header.dart';
import 'confirmation_ticket.dart';
import 'late_tap_guard.dart';
import 'sale_step_layout.dart';
import 'whatsapp_receipt_sheet.dart';

/// Étape « Vente enregistrée » : monnaie à rendre, reçu et « Nouvelle vente ».
///
/// La vente est déjà enregistrée et le panier vidé : rien ici ne peut la
/// défaire. Une impression ratée le rappelle et propose de réessayer.
class SaleConfirmationView extends ConsumerStatefulWidget {
  /// Crée l'étape.
  const SaleConfirmationView({
    required this.completed,
    required this.layout,
    required this.onNewSale,
    super.key,
  });

  /// Vente enregistrée, avec ses articles et la monnaie à rendre.
  final CompletedSale completed;

  /// Place disponible.
  final SaleStepLayout layout;

  /// Revient au catalogue, prêt pour la vente suivante.
  final VoidCallback onNewSale;

  @override
  ConsumerState<SaleConfirmationView> createState() =>
      _SaleConfirmationViewState();
}

/// Où en est l'envoi de la vente au serveur, qui lui donne son numéro.
enum _Sending { numbered, inProgress, offline, retrying, rejected }

class _SaleConfirmationViewState extends ConsumerState<SaleConfirmationView> {
  bool _isPrinting = false;
  bool _isPrinted = false;
  bool _isLeaving = false;

  /// Cause de la dernière impression ratée ; `null` = pas d'échec.
  String? _printError;
  String? _pdfError;

  Decimal get _change => widget.completed.change;

  Future<void> _print(Sale sale) async {
    setState(() => _isPrinting = true);
    String? error;
    try {
      await ref
          .read(printerProvider.notifier)
          .print(sale: sale, items: widget.completed.items);
    } on PrintException catch (e) {
      error = e.userMessage;
    } catch (e) {
      error = errorToFrench(e);
    }
    if (!mounted) return;
    setState(() {
      _isPrinting = false;
      _isPrinted = error == null;
      _printError = error;
    });
  }

  Future<void> _sharePdf(Sale sale) async {
    setState(() => _pdfError = null);
    try {
      await shareSaleReceiptPdf(ref, sale);
    } catch (e) {
      if (mounted) setState(() => _pdfError = errorToFrench(e));
    }
  }

  void _sendWhatsApp(Sale sale) => unawaited(
    showWhatsAppReceiptSheet(
      context,
      sale: sale,
      items: widget.completed.items,
    ),
  );

  /// Un double appui ne quitte l'étape qu'une fois.
  void _startNewSale() {
    if (_isLeaving) return;
    _isLeaving = true;
    widget.onNewSale();
  }

  _Sending _sendingOf(Sale sale, {required bool isOnline}) {
    if (sale.receiptNumber > 0) return _Sending.numbered;
    // Refusée définitivement par le serveur : elle n'aura jamais de numéro.
    final isRejected =
        ref
            .watch(rejectedOperationsProvider)
            .value
            ?.any((op) => op.entityId == sale.id) ??
        false;
    if (isRejected) return _Sending.rejected;
    if (!isOnline) return _Sending.offline;
    // Synchro terminée depuis la vente, qui n'a pourtant pas de numéro :
    // elle n'est pas passée. Plus ancienne, elle ne la concerne pas.
    // `widget.completed.sale` : drift arrondit l'heure de création à la
    // seconde.
    final endedAt = switch (ref.watch(syncOrchestratorProvider)) {
      SyncStatusError(:final failedAt) => failedAt,
      SyncStatusIdle(:final lastSyncAt) => lastSyncAt,
      SyncStatusSyncing() => null,
    };
    return endedAt?.isAfter(widget.completed.sale.createdAt) ?? false
        ? _Sending.retrying
        : _Sending.inProgress;
  }

  /// Montants payés. En espèces, le montant reçu : total et monnaie rendue. En
  /// deux fois, les deux parts, sans celle qui vaut 0.
  List<(String, Decimal)> _payments(Sale sale, {String cash = 'Espèces'}) {
    final total = sale.totalAmount;
    switch (sale.paymentMethod) {
      case PaymentMethod.cash:
        return [(cash, total + _change)];
      case PaymentMethod.orangeMoney || PaymentMethod.mtn || PaymentMethod.wave:
        return [(sale.paymentMethod.label, total)];
      case PaymentMethod.mixed:
        final mobileMoney = widget.completed.mobileMoney ?? Decimal.zero;
        return [
          if (total > mobileMoney || mobileMoney == Decimal.zero)
            ('Espèces', total - mobileMoney),
          if (mobileMoney > Decimal.zero) ('Mobile money', mobileMoney),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Version drift en direct : le numéro de reçu apparaît dès la synchro.
    final sale =
        ref.watch(saleByIdProvider(widget.completed.sale.id)).value ??
        widget.completed.sale;
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final sending = _sendingOf(sale, isOnline: isOnline);
    final layout = widget.layout;
    final header = ConfirmationHeader(
      layout: layout,
      announcement: _change > Decimal.zero
          ? 'Vente enregistrée. À rendre au client : ${formatFcfa(_change)}'
          : 'Vente enregistrée',
      status: _status(sale, sending),
    );
    final notices = [
      if (_change > Decimal.zero)
        AmountBanner(label: 'À rendre au client', amount: _change),
      ?_sendingNotice(sending),
      if (_printError case final error?) _printFailure(sale, error),
    ];
    final receiptActions = _receiptActions(sale, sending, isOnline: isOnline);
    final newSale = LateTapGuard(
      child: PrimaryButton(
        label: 'Nouvelle vente',
        icon: AppIcons.plus,
        height: AppSpacing.buttonHeight,
        onPressed: _startNewSale,
      ),
    );

    return ColoredBox(
      color: AppColors.of(context).canvas,
      child: layout == SaleStepLayout.compact
          ? _twoColumns(sale, header, notices, receiptActions, newSale)
          : _oneColumn([
              header,
              SizedBox(height: layout == SaleStepLayout.page ? 20 : 12),
              ..._spaced([
                ...notices,
                // Reçu non imprimé : la suite à donner passe avant le ticket.
                if (_printError == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ticket(sale, sending),
                  ),
                _column(receiptActions),
              ], layout == SaleStepLayout.page ? 14 : AppSpacing.s12),
            ], newSale),
    );
  }

  Widget _oneColumn(List<Widget> children, Widget newSale) {
    final isPanel = widget.layout == SaleStepLayout.panel;
    final margin = isPanel ? AppSpacing.s20 : AppSpacing.md;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SafeArea(
            left: !isPanel,
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                margin,
                isPanel ? AppSpacing.lg : 14,
                margin,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.of(context).border),
            ),
          ),
          // Le fond descend sous la barre du système, pas le bouton.
          child: SafeArea(
            top: false,
            left: !isPanel,
            minimum: EdgeInsets.only(bottom: isPanel ? 18 : 10),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                margin,
                isPanel ? 14 : 10,
                margin,
                0,
              ),
              child: newSale,
            ),
          ),
        ),
      ],
    );
  }

  /// Téléphone en paysage : la vente à gauche, les actions à droite.
  Widget _twoColumns(
    Sale sale,
    Widget header,
    List<Widget> notices,
    List<Widget> receiptActions,
    Widget newSale,
  ) {
    final border = AppColors.of(context).border;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: border)),
                ),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      14,
                      AppSpacing.md,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        const SizedBox(height: AppSpacing.s20),
                        ..._spaced(notices, AppSpacing.s12),
                        DefinitionRow(
                          label: 'Total',
                          value: formatFcfa(sale.totalAmount),
                          emphasized: true,
                        ),
                        for (final (label, amount) in _payments(
                          sale,
                          cash: 'Espèces reçues',
                        ))
                          DefinitionRow(
                            label: label,
                            value: formatFcfa(amount),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              // Petit téléphone : la moitié de l'écran au plus.
              width: (constraints.maxWidth * 0.45).clamp(0, 340),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  14,
                  AppSpacing.md,
                  0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Seules les actions du reçu défilent : « Nouvelle vente »
                    // reste toujours visible.
                    Flexible(
                      child: SingleChildScrollView(
                        child: _column(receiptActions, gap: 10),
                      ),
                    ),
                    const SizedBox(height: 28),
                    newSale,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _column(List<Widget> children, {double gap = AppSpacing.sm}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: _spaced(children, gap),
  );

  List<Widget> _spaced(List<Widget> children, double gap) => [
    for (final (index, child) in children.indexed) ...[
      if (index > 0) SizedBox(height: gap),
      child,
    ],
  ];

  /// Ligne sous le titre. Le numéro 0 veut dire « pas encore attribué » : il
  /// n'est jamais affiché.
  Widget _status(Sale sale, _Sending sending) => switch (sending) {
    _Sending.inProgress => const StatusIndicator(
      label: 'Numéro du reçu en cours…',
      tone: StatusTone.neutral,
      wrap: true,
    ),
    _Sending.retrying => const StatusIndicator(
      label: 'Vente enregistrée ici. Envoi réessayé automatiquement.',
      tone: StatusTone.warning,
      wrap: true,
    ),
    _Sending.numbered || _Sending.offline || _Sending.rejected => Text(
      sending == _Sending.numbered
          ? 'Vente n° ${sale.receiptNumber}, ${_methodInSentence(sale)}'
          : 'Gardée sur ce téléphone',
      style: AppTypography.body.copyWith(
        color: AppColors.of(context).textSecondary,
        fontFeatures: AppTypography.tabularFigures,
      ),
    ),
  };

  /// « espèces », « espèces et mobile money » ; une marque garde ses
  /// majuscules.
  String _methodInSentence(Sale sale) => switch (sale.paymentMethod) {
    PaymentMethod.cash || PaymentMethod.mixed => _payments(
      sale,
    ).map((line) => line.$1.toLowerCase()).join(' et '),
    final method => method.label,
  };

  Widget? _sendingNotice(_Sending sending) => switch (sending) {
    _Sending.offline => const NoticeBanner(
      title: 'Pas de réseau, tout va bien',
      message: 'Vente enregistrée ici. Envoi réessayé automatiquement.',
      icon: AppIcons.cloudSlash,
    ),
    _Sending.rejected => NoticeBanner(
      title: 'Vente refusée par le serveur',
      // « Opérations refusées » n'est ouvert qu'au propriétaire.
      message: ref.watch(permissionsProvider).can(AppPermission.membersManage)
          ? 'Voir « Opérations refusées ».'
          : 'Prévenez le propriétaire.',
      tone: StatusTone.error,
    ),
    _ => null,
  };

  Widget _printFailure(Sale sale, String error) {
    final saved = sale.receiptNumber > 0
        ? 'La vente n° ${sale.receiptNumber} est bien enregistrée.'
        : 'La vente est bien enregistrée.';
    return Semantics(
      liveRegion: true,
      child: NoticeBanner(
        title: 'Reçu non imprimé',
        message: '$saved $error',
        tone: StatusTone.error,
        actionLabel: 'Configurer l’imprimante',
        onAction: () => unawaited(context.push(Routes.bluetoothSetup)),
      ),
    );
  }

  Widget _ticket(Sale sale, _Sending sending) {
    final date = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(sale.createdAt);
    return ConfirmationTicket(
      storeName: ref.watch(storeConfigProvider).value?.name,
      caption: switch (sending) {
        _Sending.numbered => 'Reçu n° ${sale.receiptNumber}, $date',
        _Sending.offline => 'Reçu numéroté dès le retour d’Internet',
        _ => date,
      },
      items: widget.completed.items,
      sale: sale,
      payments: _payments(sale),
    );
  }

  /// Imprimer, WhatsApp et PDF. Sans imprimante mémorisée, WhatsApp passe en
  /// premier ; il marche avant la synchro, contrairement au PDF.
  List<Widget> _receiptActions(
    Sale sale,
    _Sending sending, {
    required bool isOnline,
  }) {
    final colors = AppColors.of(context);
    final hasFailed = _printError != null;
    // Même règle que le détail d'une vente.
    final noPrinter = switch (ref.watch(printerProvider)) {
      PrinterDisconnected(savedMac: null) => true,
      _ => false,
    };
    final isNumbered = sending == _Sending.numbered;
    final pdfHint = _pdfError != null || sending == _Sending.rejected
        ? null
        : !isOnline
        ? 'Le reçu PDF sera disponible au retour de la connexion.'
        : !isNumbered
        ? 'Le reçu PDF sera disponible une fois la vente synchronisée.'
        : null;
    final whatsApp = SecondaryButton(
      label: 'Envoyer par WhatsApp',
      icon: AppIcons.whatsappLogo,
      onPressed: () => _sendWhatsApp(sale),
    );
    return [
      if (noPrinter) whatsApp,
      SecondaryButton(
        label: _isPrinting
            ? 'Impression…'
            : hasFailed
            ? 'Réessayer l’impression'
            : _isPrinted
            ? 'Imprimer de nouveau'
            : 'Imprimer le reçu',
        icon: AppIcons.printer,
        isLoading: _isPrinting,
        onPressed: () => _print(sale),
      ),
      if (_isPrinted)
        Semantics(
          liveRegion: true,
          child: const StatusIndicator(
            label: 'Reçu imprimé',
            tone: StatusTone.success,
          ),
        ),
      if (!noPrinter) whatsApp,
      // Le PDF est généré par le serveur : il faut le réseau et une vente déjà
      // numérotée. Hors ligne, le bandeau explique déjà l'attente.
      if (!hasFailed && sending != _Sending.offline) ...[
        SecondaryButton(
          label: 'Reçu PDF',
          icon: AppIcons.fileText,
          onPressed: isNumbered && isOnline ? () => _sharePdf(sale) : null,
        ),
        if (_pdfError ?? pdfHint case final text?)
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.metaRegular.copyWith(
              color: _pdfError == null ? colors.textSecondary : colors.error,
            ),
          ),
      ],
    ];
  }
}
