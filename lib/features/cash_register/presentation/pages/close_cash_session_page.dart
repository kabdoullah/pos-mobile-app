import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../../sales/presentation/widgets/amount_input.dart';
import '../../../sales/presentation/widgets/confirmation_header.dart';
import '../../../sales/presentation/widgets/late_tap_guard.dart';
import '../../../sales/presentation/widgets/sale_step_layout.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';
import '../../domain/entities/cash_count.dart';
import '../../domain/entities/cash_session.dart';
import '../../domain/entities/cash_summary.dart';
import '../../domain/repositories/cash_register_repository.dart';
import '../cash_register_messages.dart';
import '../providers/cash_register_providers.dart';
import '../widgets/cash_calculation.dart';
import '../widgets/cash_count_form.dart';
import '../widgets/cash_page.dart';
import '../widgets/cash_session_row.dart';
import '../widgets/discrepancy.dart';
import 'open_cash_session_page.dart';

/// Suite d'une clôture.
enum CloseFollowUp {
  /// Bilan de la journée (clôture ordinaire).
  details,

  /// Passation par le sortant (TD-5) : il rend la main, le choix du profil
  /// s'affiche, le suivant ouvrira sa caisse.
  switchOperator,

  /// Passation par l'entrant (TD-5) : il ouvre aussitôt sa caisse, avec son
  /// propre fond.
  reopen;

  /// Valeur du paramètre `then` de la route de clôture.
  String get query => name;

  /// Lit le paramètre `then` (absent ou inconnu : [details]).
  static CloseFollowUp fromQuery(String? value) =>
      values.firstWhere((v) => v.name == value, orElse: () => details);
}

/// Clôture de la caisse en deux étapes : comptage du tiroir sans le montant
/// attendu, puis l'écart, avec une explication obligatoire s'il y en a un, et
/// une confirmation. Une clôture ordinaire finit sur le bilan de la journée.
class CloseCashSessionPage extends ConsumerStatefulWidget {
  /// Crée l'écran de clôture.
  const CloseCashSessionPage({this.then = CloseFollowUp.details, super.key});

  /// Suite de la clôture.
  final CloseFollowUp then;

  @override
  ConsumerState<CloseCashSessionPage> createState() =>
      _CloseCashSessionPageState();
}

class _CloseCashSessionPageState extends ConsumerState<CloseCashSessionPage> {
  /// Session en cours d'écriture : elle quitte la caisse active avant la fin
  /// de la clôture, et le formulaire doit rester affiché jusque-là.
  CashSession? _closing;

  /// Session clôturée, pour le bilan.
  CashSession? _closed;

  static const _title = 'Clôturer la caisse';

  @override
  Widget build(BuildContext context) {
    final closed = _closed;
    if (closed != null) return _ClosedView(session: closed);
    final active = ref.watch(activeCashSessionProvider);
    final session = _closing ?? active.value;
    if (session == null) {
      return CashPage.body(
        title: _title,
        body: active.when(
          loading: () => const CashPageSkeleton(),
          error: (_, _) => EmptyState(
            icon: AppIcons.warning,
            title: 'Caisse indisponible',
            message: 'Impossible de lire la caisse sur ce téléphone.',
            actionLabel: 'Réessayer',
            onAction: () => ref.invalidate(activeCashSessionProvider),
          ),
          data: (_) => EmptyState(
            icon: AppIcons.money,
            title: 'Aucune caisse ouverte',
            message: 'Il n’y a pas de caisse à clôturer sur ce téléphone.',
            actionLabel: 'Retour',
            onAction: () => context.pop(),
          ),
        ),
      );
    }
    final summary = ref.watch(cashSummaryProvider(session.id));
    final data = summary.value;
    if (data == null) {
      return CashPage.body(
        title: _title,
        body: summary.hasError
            ? EmptyState(
                icon: AppIcons.warning,
                title: 'Montant attendu indisponible',
                message: cashRegisterErrorMessage(summary.error!),
                actionLabel: 'Réessayer',
                onAction: () => ref.invalidate(cashSummaryProvider(session.id)),
              )
            : const CashPageSkeleton(),
      );
    }
    return _CloseForm(
      summary: data,
      then: widget.then,
      onClosing: (isClosing) =>
          setState(() => _closing = isClosing ? session : null),
      onClosed: (closed) => setState(() => _closed = closed),
    );
  }
}

class _CloseForm extends ConsumerStatefulWidget {
  const _CloseForm({
    required this.summary,
    required this.then,
    required this.onClosing,
    required this.onClosed,
  });

  final CashSummary summary;
  final CloseFollowUp then;

  /// Écriture commencée (vrai), ou échouée (faux).
  final ValueChanged<bool> onClosing;

  /// Clôture ordinaire enregistrée.
  final ValueChanged<CashSession> onClosed;

  @override
  ConsumerState<_CloseForm> createState() => _CloseFormState();
}

/// Deux étapes : 1. compter le tiroir « à l'aveugle » (le montant attendu
/// n'est pas affiché, pour ne pas ajuster le comptage) ; 2. l'écart et son
/// explication. Le montant attendu n'est jamais modifié.
class _CloseFormState extends ConsumerState<_CloseForm> {
  final _noteController = TextEditingController();
  CashCount _count = CashCount.empty();

  /// Montant saisi en mode « Total seulement ».
  Decimal? _typedAmount;

  /// Mode de comptage figé en passant à l'écart.
  bool _countedByDenomination = true;
  bool _showResult = false;
  String? _countedError;
  String? _noteError;
  String? _formError;

  /// De l'appui sur « Clôturer » à la fin : une seule clôture à la fois.
  bool _isSubmitting = false;
  bool _isLoading = false;

  Decimal get _counted =>
      _countedByDenomination ? _count.total : _typedAmount ?? Decimal.zero;

  Decimal get _discrepancy => _counted - widget.summary.expectedAmount;

  bool get _noteRequired => _discrepancy != Decimal.zero;

  bool get _isMissingNote =>
      _noteRequired && _noteController.text.trim().isEmpty;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _continue(bool byDenomination) {
    if (!byDenomination && _typedAmount == null) {
      setState(() => _countedError = 'Saisissez le montant compté.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _countedByDenomination = byDenomination;
      _countedError = null;
      _noteError = null;
      _formError = null;
      _showResult = true;
    });
  }

  void _recount() => setState(() => _showResult = false);

  /// Quitter par le menu latéral efface le comptage : le dire avant.
  Future<bool> _confirmLeave() async {
    if (_isSubmitting) return false;
    final hasStarted =
        _showResult || _typedAmount != null || _count.total > Decimal.zero;
    if (!hasStarted) return true;
    return showConfirmDialog(
      context,
      title: 'Abandonner ce comptage ?',
      message:
          'La caisse reste ouverte. Il faudra recompter le tiroir pour la '
          'clôturer.',
      confirmLabel: 'Abandonner',
      cancelLabel: 'Continuer le comptage',
    );
  }

  Future<void> _submit() async {
    if (_isSubmitting || _isMissingNote) return;
    _isSubmitting = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            _ConfirmCloseDialog(counted: _counted, discrepancy: _discrepancy),
      );
      if ((confirmed ?? false) && mounted) await _close();
    } finally {
      _isSubmitting = false;
    }
  }

  Future<void> _close() async {
    // Capturés avant l'écriture : selon la suite, cette page peut être
    // démontée avant la fin.
    final router = GoRouter.of(context);
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    final auth = ref.read(authProvider.notifier);
    widget.onClosing(true);
    setState(() {
      _isLoading = true;
      _noteError = null;
      _formError = null;
    });
    try {
      final closed = await ref
          .read(cashRegisterControllerProvider.notifier)
          .close(
            countedAmount: _counted,
            count: _countedByDenomination ? _count : null,
            note: _noteController.text,
          );
      if (widget.then == CloseFollowUp.details) {
        if (mounted) widget.onClosed(closed);
        return;
      }
      messenger.showSnackBar(const SnackBar(content: Text('Caisse clôturée')));
      router.pop();
      if (widget.then == CloseFollowUp.switchOperator) {
        await auth.switchOperator();
        return;
      }
      unawaited(
        rootNavigator.push<bool>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const OpenCashSessionPage(
              title: 'Ouvrir votre caisse',
              message:
                  'La caisse précédente est clôturée. Comptez votre fond '
                  'de caisse pour commencer.',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      widget.onClosing(false);
      final message = cashRegisterErrorMessage(e);
      final code = e is CashRegisterException ? e.code : null;
      setState(() {
        switch (code) {
          case CashRegisterException.noteRequired:
            _noteError =
                'Le montant attendu a changé : expliquez l’écart avant de '
                'clôturer.';
          case CashRegisterException.noteTooLong:
            _noteError = message;
          default:
            _formError = message;
        }
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Retour à l'étape 2 : revenir au comptage, pas quitter.
    canPop: !_showResult && !_isLoading,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_isLoading) _recount();
    },
    child: _showResult ? _resultStep() : _countStep(),
  );

  /// Étape 1 : comptage, sans le montant attendu.
  Widget _countStep() {
    // Billetterie : formule Starter (ADR-0017) ; sinon « Total seulement ».
    final canCount = ref.watch(entitlementsProvider).can(PlanFeature.cashCount);
    final byDenomination =
        canCount && (ref.watch(cashCountByDenominationProvider).value ?? true);
    final isShort = isShortWindow(context);
    void setCount(CashCount count) => setState(() => _count = count);
    return TourLauncher(
      key: const ValueKey('count'),
      tour: Tour.closeRegister,
      child: CashPage(
        title: 'Clôturer la caisse',
        actions: const [CashStepCount(1)],
        confirmLeave: _confirmLeave,
        columnsFrom: cashCountColumnsFrom,
        sideTitle: 'Pièces',
        footer: byDenomination
            ? CashCountFooter(
                total: _count.total,
                onContinue: () => _continue(true),
              )
            : PrimaryButton(
                label: 'Continuer',
                height: AppSpacing.buttonHeight,
                onPressed: () => _continue(false),
              ),
        side: byDenomination
            ? [
                CashCountSection(
                  isBill: false,
                  hasTitle: !isShort,
                  count: _count,
                  onChanged: setCount,
                ),
              ]
            : null,
        children: [
          if (!isShort || !byDenomination)
            Text(
              byDenomination
                  ? 'Comptez le tiroir coupure par coupure. Le montant attendu '
                        's’affiche ensuite.'
                  : 'Comptez tout l’argent du tiroir. Le montant attendu '
                        's’affiche ensuite.',
              style: AppTypography.body.copyWith(
                color: AppColors.of(context).textSecondary,
              ),
            ),
          CashCountModeSelector(
            byDenomination: byDenomination,
            onChanged: (value) => changeCashCountMode(context, ref, value),
          ),
          if (byDenomination)
            TourTarget(
              stop: TourStop.countBills,
              child: CashCountSection(
                isBill: true,
                // En paysage, la place manque : les coupures se reconnaissent.
                hasTitle: !isShort,
                count: _count,
                onChanged: setCount,
              ),
            )
          else
            AmountInput(
              label: 'Total compté',
              hint: '0',
              value: _typedAmount,
              errorText: _countedError,
              large: true,
              onChanged: (value) => setState(() {
                _typedAmount = value;
                _countedError = null;
              }),
            ),
          if (!canCount)
            const NoticeBanner(
              title: 'Billets et pièces',
              message:
                  'Compter coupure par coupure fait partie de la formule '
                  'Starter.',
            ),
        ],
      ),
    );
  }

  /// Étape 2 : l'écart, son explication, puis la clôture.
  Widget _resultStep() {
    final summary = widget.summary;
    return CashPage(
      key: const ValueKey('result'),
      title: 'Clôturer la caisse',
      actions: const [CashStepCount(2)],
      confirmLeave: _confirmLeave,
      gap: AppSpacing.s20,
      footer: LateTapGuard(
        child: PrimaryButton(
          label: 'Clôturer la caisse',
          height: AppSpacing.buttonHeight,
          isLoading: _isLoading,
          onPressed: _isLoading || _isMissingNote ? null : _submit,
        ),
      ),
      side: [
        CashCalculation(CashFigures.fromSummary(summary)),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _isLoading ? null : _recount,
            icon: const Icon(AppIcons.arrowUUpLeft, size: 20),
            label: const Text('Recompter le tiroir'),
          ),
        ),
      ],
      children: [
        if (summary.rejectedCashRefunds > Decimal.zero)
          RejectedRefundsNotice(summary.rejectedCashRefunds),
        CountResult(expected: summary.expectedAmount, counted: _counted),
        AppTextField(
          label: _noteRequired
              ? 'Expliquez l’écart (obligatoire)'
              : 'Commentaire (facultatif)',
          hint: _noteRequired
              ? 'Ex. : monnaie rendue en trop'
              : 'Ajouter un mot',
          controller: _noteController,
          errorText: _noteError,
          maxLines: 3,
          minLines: 1,
          readOnly: _isLoading,
          maxLength: CashRegisterException.maxNoteLength,
          counterFrom: CashRegisterException.maxNoteLength - 100,
          // Le bouton « Clôturer » dépend de l'explication.
          onChanged: (_) => setState(() => _noteError = null),
        ),
        if (_formError case final error?)
          NoticeBanner(tone: StatusTone.error, message: error),
      ],
    );
  }
}

/// Confirmation avant l'action définitive.
class _ConfirmCloseDialog extends StatelessWidget {
  const _ConfirmCloseDialog({required this.counted, required this.discrepancy});

  final Decimal counted;
  final Decimal discrepancy;

  @override
  Widget build(BuildContext context) => AppDialog(
    title: keepCurrencyWithAmount('Clôturer avec ${formatFcfa(counted)} ?'),
    message: [
      if (discrepancy != Decimal.zero)
        '${discrepancyLabel(discrepancy)} ${formatFcfa(discrepancy.abs())}.',
      'La caisse sera fermée jusqu’à la prochaine ouverture.',
    ].join(' '),
    actions: [
      LateTapGuard(
        child: PrimaryButton(
          label: 'Clôturer la caisse',
          onPressed: () => popOnce(context, true),
        ),
      ),
      LateTapGuard(
        child: SecondaryButton(
          label: 'Revenir',
          onPressed: () => popOnce(context, false),
        ),
      ),
    ],
  );
}

/// « Caisse clôturée » : le résultat du comptage et la journée.
class _ClosedView extends StatelessWidget {
  const _ClosedView({required this.session});

  final CashSession session;

  @override
  Widget build(BuildContext context) {
    final expected = session.clientExpectedAmount;
    final counted = session.countedAmount;
    void finish() => context.go(Routes.home);
    final isEvening = (session.closedAt?.toLocal().hour ?? 0) >= 17;
    final width = MediaQuery.sizeOf(context).width;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) finish();
      },
      child: CashPage(
        key: const ValueKey('closed'),
        title: 'Caisse clôturée',
        hasHeader: false,
        gap: AppSpacing.s20,
        footer: LateTapGuard(
          child: PrimaryButton(
            label: 'Terminé',
            height: AppSpacing.buttonHeight,
            onPressed: finish,
          ),
        ),
        side: const [_Day()],
        after: [
          Text(
            isEvening
                ? 'Demain matin, comptez le tiroir et ouvrez la caisse pour '
                      'vendre.'
                : 'Pour vendre à nouveau, comptez le tiroir et ouvrez la '
                      'caisse.',
            style: AppTypography.body.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s20),
            child: ConfirmationHeader(
              layout: width < ResponsiveBreakpoints.medium
                  ? SaleStepLayout.page
                  : SaleStepLayout.compact,
              title: 'Caisse clôturée',
              announcement: 'Caisse clôturée',
              status: const SizedBox.shrink(),
            ),
          ),
          if (expected != null && counted != null)
            CountResult(expected: expected, counted: counted),
        ],
      ),
    );
  }
}

/// « Votre journée » : les mêmes chiffres que l'accueil. Un vendeur n'y voit
/// que ses ventes, jamais le bénéfice.
class _Day extends ConsumerWidget {
  const _Day();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(dailySummaryProvider);
    final stats = day.value;
    final margin =
        ref.watch(permissionsProvider).can(AppPermission.salesViewAll)
        ? ref.watch(todayMarginSummaryProvider).value
        : null;
    String line(String label, Decimal amount) =>
        '$label : ${formatFcfa(amount)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Votre journée'),
        if (stats == null)
          day.hasError
              ? const NoticeBanner(
                  tone: StatusTone.error,
                  message: 'Impossible de lire les ventes du jour.',
                )
              : const SkeletonBox(height: 180)
        else ...[
          DefinitionRow(
            label: 'Chiffre d’affaires',
            value: formatFcfa(stats.totalAmount),
            emphasized: true,
          ),
          DefinitionRow(label: 'Ventes', value: '${stats.saleCount}'),
          DefinitionRow(
            label: 'Espèces',
            value: formatAmount(stats.cashTotal),
            semanticsLabel: line('Espèces', stats.cashTotal),
          ),
          DefinitionRow(
            label: 'Mobile money',
            value: formatAmount(stats.mobileMoneyTotal),
            semanticsLabel: line('Mobile money', stats.mobileMoneyTotal),
          ),
          if (margin != null) ...[
            DefinitionRow(
              label: 'Bénéfice estimé',
              value: formatAmount(margin.margin),
              semanticsLabel: line('Bénéfice estimé', margin.margin),
            ),
            if (margin.hasUnknownCost)
              Text(
                'Bénéfice partiel : des produits n’ont pas de prix d’achat.',
                style: AppTypography.metaRegular.copyWith(
                  color: AppColors.of(context).textSecondary,
                ),
              ),
          ],
        ],
      ],
    );
  }
}
