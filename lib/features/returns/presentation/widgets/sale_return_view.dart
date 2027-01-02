import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../../../cash_register/domain/repositories/cash_register_repository.dart';
import '../../../cash_register/presentation/pages/open_cash_session_page.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../../sales/presentation/widgets/sale_step_layout.dart';
import '../../domain/entities/returnable_line.dart';
import '../providers/returns_providers.dart';
import 'return_confirmation_sheet.dart';
import 'return_quantities_step.dart';
import 'return_refund_step.dart';
import 'return_success_view.dart';

/// Retour d'articles d'une vente, en 2 étapes : ce que rapporte le client
/// (quantités), puis l'état de chaque article, le motif et le remboursement ;
/// enfin récapitulatif et confirmation.
///
/// Dans une page sur téléphone, à la place du détail de la vente sur tablette.
class SaleReturnView extends ConsumerStatefulWidget {
  /// Crée le retour de [sale].
  const SaleReturnView({
    required this.sale,
    required this.layout,
    required this.onClose,
    super.key,
  });

  /// Vente d'origine, telle qu'à l'ouverture : elle identifie la saisie.
  final Sale sale;

  /// Page ou panneau.
  final SaleStepLayout layout;

  /// Quitte le retour, terminé ou abandonné.
  final VoidCallback onClose;

  @override
  ConsumerState<SaleReturnView> createState() => SaleReturnViewState();
}

/// État de [SaleReturnView], lu par l'écran qui l'héberge.
class SaleReturnViewState extends ConsumerState<SaleReturnView> {
  final _noteController = TextEditingController();

  /// Verrou, du récapitulatif à la fin de l'écriture : un seul enregistrement
  /// à la fois.
  final _footerKey = GlobalKey();
  bool _isSubmitting = false;
  bool _isSaving = false;

  /// Étape affichée : 1 = quantités, 2 = état, motif et remboursement. La
  /// saisie vit dans le brouillon : revenir à l'étape 1 ne perd rien.
  int _step = 1;

  ReturnDraft get _draft => ref.read(returnDraftProvider(widget.sale).notifier);

  ReturnDraftState get _state => ref.read(returnDraftProvider(widget.sale));

  bool get _hasInput =>
      _state.saved == null && _state.quantities.values.any((q) => q > 0);

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  /// Accepte de quitter le retour : une saisie commencée n'est pas jetée sur
  /// un appui à côté, un enregistrement en cours n'est pas interrompu.
  Future<bool> confirmLeave() async {
    if (_isSubmitting) return false;
    if (!_hasInput) return true;
    return showConfirmDialog(
      context,
      title: 'Abandonner ce retour ?',
      message: 'Rien n’est enregistré. Ce que vous avez saisi sera perdu.',
      confirmLabel: 'Abandonner',
      cancelLabel: 'Continuer le retour',
      isDangerous: true,
    );
  }

  /// Revient à l'étape précédente, ou quitte le retour.
  Future<void> back() async {
    if (_isSubmitting) return;
    if (_state.saved == null && _step == 2) {
      setState(() => _step = 1);
      return;
    }
    if (await confirmLeave() && mounted) widget.onClose();
  }

  Future<void> _refund(List<ReturnableLine> lines) async {
    final draft = _state;
    final reason = draft.reason;
    if (_isSubmitting || reason == null) return;
    setState(() => _isSubmitting = true);
    var isCashRegisterClosed = false;
    try {
      final confirmed = await showReturnConfirmationSheet(
        context,
        selections: draft.selections(lines),
        reason: reason,
        note: draft.note,
        refundMethod: draft.refundMethod,
        total: draft.refundTotal(lines),
      );
      if (!confirmed || !mounted) return;
      setState(() => _isSaving = true);
      final saved = await ref
          .read(saleReturnSubmissionProvider.notifier)
          .submit(sale: widget.sale, lines: lines, draft: draft);
      if (mounted) _draft.markSaved(saved);
    } catch (e) {
      if (e is CashRegisterException &&
          e.code == CashRegisterException.noOpenSession) {
        isCashRegisterClosed = true;
      } else if (mounted) {
        _showMessage('Retour non enregistré : ${errorToFrench(e)}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isSaving = false;
        });
      }
    }
    if (isCashRegisterClosed && mounted) await _openCashSession();
  }

  /// Remboursement en espèces caisse fermée : rien n'est enregistré et la
  /// saisie est conservée. Le commerçant ouvre la caisse puis valide de
  /// nouveau lui-même.
  Future<void> _openCashSession() async {
    final opened = await showOpenCashSession(
      context,
      title: 'Ouvrez la caisse pour rembourser',
      message:
          'Un remboursement en espèces sort du tiroir : la caisse doit être '
          'ouverte. Le retour n’est pas encore enregistré.',
    );
    if (opened && mounted) {
      _showMessage('Caisse ouverte. Validez de nouveau le retour.');
    }
  }

  /// Message temporisé, au-dessus de « Rembourser » : il ne couvre pas le
  /// bouton qu'il demande de toucher.
  void _showMessage(String text) {
    final footer = _footerKey.currentContext?.size?.height ?? 0;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          margin: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            footer + AppSpacing.sm,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(returnDraftProvider(widget.sale));
    final lines = ref.watch(returnableLinesProvider(widget.sale));
    final saved = draft.saved;
    final isPage = widget.layout == SaleStepLayout.page;
    final content = saved != null
        ? ReturnSuccessView(
            sale: widget.sale,
            saved: saved,
            lines: lines.value ?? const [],
            layout: widget.layout,
            onDone: widget.onClose,
          )
        : lines.when(
            loading: () => const _Loading(),
            error: (e, _) => EmptyState(
              icon: AppIcons.warning,
              title: 'Vente introuvable',
              message: errorToFrench(e),
            ),
            data: (lines) => _steps(lines, draft),
          );
    if (!isPage) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (saved == null) _panelHeader(),
          Expanded(child: content),
        ],
      );
    }
    return PopScope(
      canPop: !_isSubmitting && _step == 1 && !_hasInput || saved != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(back());
      },
      child: Scaffold(
        appBar: saved != null
            ? null
            : PageAppBar(title: _title, actions: [_StepCount(_step)]),
        body: SafeArea(
          top: saved != null,
          bottom: false,
          child: ContentWidth(child: content),
        ),
      ),
    );
  }

  String get _title => _step == 1
      ? 'Retour, vente n° ${widget.sale.receiptNumber}'
      : 'État et remboursement';

  Widget _panelHeader() => PanelHeader(
    title: _title,
    leading: Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: IconButton(
        tooltip: 'Retour',
        onPressed: back,
        icon: const Icon(AppIcons.arrowLeft),
      ),
    ),
    actions: [_StepCount(_step)],
  );

  Widget _steps(List<ReturnableLine> lines, ReturnDraftState draft) {
    if (lines.isEmpty) {
      return const EmptyState(
        icon: AppIcons.receipt,
        title: 'Articles indisponibles',
        message:
            'Le détail de cette vente n’est pas encore sur cet appareil. '
            'Synchronisez puis réessayez.',
      );
    }
    if (!lines.any((l) => l.returnableQuantity > 0)) {
      return EmptyState(
        icon: AppIcons.check,
        title: 'Tous les articles ont déjà été retournés',
        message: 'Il n’y a plus rien à rembourser sur cette vente.',
        moreActions: [
          SecondaryButton(label: 'Voir la vente', onPressed: widget.onClose),
        ],
      );
    }
    final margin = widget.layout == SaleStepLayout.panel
        ? AppSpacing.s20
        : AppSpacing.md;
    final selections = draft.selections(lines);
    final total = draft.refundTotal(lines);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            key: ValueKey(_step),
            padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: _step == 1
                ? returnQuantitiesStep(
                    context,
                    lines: lines,
                    draft: draft,
                    onQuantity: _draft.setQuantity,
                  )
                : returnRefundStep(
                    context,
                    sale: widget.sale,
                    selections: selections,
                    draft: draft,
                    noteController: _noteController,
                    onCondition: _draft.setCondition,
                    onReason: _draft.setReason,
                    onNote: _draft.setNote,
                    onRefundMethod: _draft.setRefundMethod,
                  ),
          ),
        ),
        BottomActionBar(
          key: _footerKey,
          margin: margin,
          child: _step == 1
              ? _TotalAndContinue(
                  total: total,
                  onContinue: selections.isEmpty
                      ? null
                      : () => setState(() => _step = 2),
                )
              : _RefundButton(
                  total: total,
                  missing: selections.isEmpty
                      ? 'Choisissez au moins un article'
                      : draft.reason == null
                      ? 'Choisissez le motif'
                      : draft.needsNote
                      ? 'Précisez le motif'
                      : null,
                  isSaving: _isSaving,
                  onPressed: () => _refund(lines),
                ),
        ),
      ],
    );
  }
}

/// « 1 sur 2 », à droite du titre.
class _StepCount extends StatelessWidget {
  const _StepCount(this.step);

  final int step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.sm, right: AppSpacing.xs),
    child: Text(
      '$step sur 2',
      semanticsLabel: 'Étape $step sur 2',
      style: AppTypography.metaRegular.copyWith(
        color: AppColors.of(context).textSecondary,
      ),
    ),
  );
}

/// Étape 1 : le montant à rembourser et « Continuer » côte à côte.
class _TotalAndContinue extends StatelessWidget {
  const _TotalAndContinue({required this.total, required this.onContinue});

  final Decimal total;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final amount = Semantics(
      container: true,
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'À rembourser',
            style: AppTypography.meta.copyWith(color: colors.textSecondary),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              amountSpan(
                total,
                AppTypography.figureLarge.copyWith(
                  fontSize: 24,
                  height: 1.1,
                  color: colors.textPrimary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
    final button = PrimaryButton(
      label: 'Continuer',
      height: 58,
      onPressed: onContinue,
    );
    return context.hasLargeText
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [amount, button],
          )
        : Row(
            spacing: AppSpacing.s12,
            children: [
              Expanded(child: amount),
              SizedBox(width: 158, child: button),
            ],
          );
  }
}

/// Étape 2 : « Rembourser 1 500 FCFA », et ce qui manque pour continuer.
class _RefundButton extends StatelessWidget {
  const _RefundButton({
    required this.total,
    required this.missing,
    required this.isSaving,
    required this.onPressed,
  });

  final Decimal total;
  final String? missing;
  final bool isSaving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (missing case final missing?)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Text(
            missing,
            style: AppTypography.metaRegular.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ),
      PrimaryButton(
        label: 'Rembourser ${formatFcfa(total)}',
        height: AppSpacing.buttonHeight,
        isLoading: isSaving,
        loadingLabel: 'Enregistrement…',
        onPressed: missing == null ? onPressed : null,
      ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSpacing.md),
    physics: const NeverScrollableScrollPhysics(),
    children: const [
      SkeletonBox(height: 70),
      SizedBox(height: AppSpacing.sm),
      SkeletonBox(height: 70),
    ],
  );
}
