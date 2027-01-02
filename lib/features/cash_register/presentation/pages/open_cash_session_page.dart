import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../sales/presentation/widgets/amount_input.dart';
import '../../../sales/presentation/widgets/late_tap_guard.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../domain/entities/cash_count.dart';
import '../../domain/entities/denomination.dart';
import '../../domain/repositories/cash_register_repository.dart';
import '../cash_register_messages.dart';
import '../providers/cash_register_providers.dart';
import '../widgets/cash_count_form.dart';
import '../widgets/cash_page.dart';

/// Ouvre l'écran « Ouvrir la caisse » par-dessus la navigation. Renvoie
/// `true` si une session a été ouverte.
///
/// [title] et [message] remplacent l'en-tête quand l'ouverture interrompt
/// une action (encaisser, rembourser) : on dit pourquoi la caisse est
/// demandée et que rien n'a été enregistré.
Future<bool> showOpenCashSession(
  BuildContext context, {
  String? title,
  String? message,
}) async {
  final opened = await Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => OpenCashSessionPage(title: title, message: message),
    ),
  );
  return opened ?? false;
}

/// Ouverture de caisse : total du tiroir ou comptage billets et pièces (le
/// fond de caisse est leur somme), selon le mode mémorisé, puis commentaire
/// facultatif.
class OpenCashSessionPage extends ConsumerStatefulWidget {
  /// Crée l'écran d'ouverture.
  const OpenCashSessionPage({this.title, this.message, super.key});

  /// Titre contextuel, « Ouvrir la caisse » par défaut.
  final String? title;

  /// Explication contextuelle, question de comptage par défaut.
  final String? message;

  @override
  ConsumerState<OpenCashSessionPage> createState() =>
      _OpenCashSessionPageState();
}

class _OpenCashSessionPageState extends ConsumerState<OpenCashSessionPage> {
  final _noteController = TextEditingController();
  CashCount _count = CashCount.empty();
  Decimal? _amount;
  String? _amountError;
  String? _noteError;
  String? _formError;
  bool _isLoading = false;

  /// Champ commentaire affiché (replié par défaut : facultatif).
  bool _showNote = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit(bool byDenomination) async {
    if (_isLoading) return;
    final amount = byDenomination ? _count.total : _amount;
    if (amount == null) {
      setState(() => _amountError = 'Saisissez le fond de caisse.');
      return;
    }
    setState(() {
      _amountError = null;
      _noteError = null;
      _formError = null;
      _isLoading = true;
    });
    try {
      await ref
          .read(cashRegisterControllerProvider.notifier)
          .open(
            openingAmount: amount,
            count: byDenomination ? _count : null,
            note: _noteController.text,
          );
      if (mounted) popOnce(context, true);
    } catch (e) {
      if (!mounted) return;
      // Erreur de saisie sous son champ ; refus (caisse déjà ouverte, réseau)
      // en bas de la page.
      final message = cashRegisterErrorMessage(e);
      final code = e is CashRegisterException ? e.code : null;
      setState(() {
        switch (code) {
          case CashRegisterException.invalidAmount when !byDenomination:
            _amountError = message;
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

  void _setAmount(Decimal? value) => setState(() {
    _amount = value;
    _amountError = null;
  });

  /// Comptage de la dernière clôture ramené aux coupures proposées.
  static CashCount _resumable(CashCount last) {
    var count = CashCount.empty();
    for (final d in fcfaDenominations) {
      count = count.withQuantity(d, last.quantityOf(d));
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    // Billetterie : formule Starter (ADR-0017) ; sinon « Total seulement ».
    final canCount = ref.watch(entitlementsProvider).can(PlanFeature.cashCount);
    final byDenomination =
        canCount && (ref.watch(cashCountByDenominationProvider).value ?? true);
    final amount = byDenomination ? _count.total : _amount;
    final hour = clock.now().hour;
    final isEvening = hour >= 18;
    final moment = hour < 12
        ? 'ce matin'
        : isEvening
        ? 'ce soir'
        : 'cet après-midi';
    void setCount(CashCount count) => setState(() => _count = count);

    return PopScope(
      // L'ouverture s'enregistre : attendre sa réponse.
      canPop: !_isLoading,
      child: CashPage(
        title: widget.title ?? 'Ouvrir la caisse',
        hasNavigation: false,
        columnsFrom: cashCountColumnsFrom,
        sideTitle: 'Pièces',
        gap: AppSpacing.md,
        footer: LateTapGuard(
          child: PrimaryButton(
            label: amount == null
                ? 'Ouvrir la caisse'
                : 'Ouvrir avec ${formatFcfa(amount)}',
            height: AppSpacing.buttonHeight,
            isLoading: _isLoading,
            onPressed: _isLoading ? null : () => _submit(byDenomination),
          ),
        ),
        side: byDenomination
            ? [
                CashCountSection(
                  isBill: false,
                  hasTitle: !isShortWindow(context),
                  count: _count,
                  onChanged: setCount,
                ),
              ]
            : null,
        after: [
          _note(),
          if (_formError case final error?)
            NoticeBanner(tone: StatusTone.error, message: error),
          if (!byDenomination)
            NoticeBanner(
              title: 'À quoi ça sert ?',
              message:
                  '${isEvening ? 'À la clôture' : 'Ce soir'}, Ma Caisse '
                  'comparera ce que vous comptez avec ce que vous devriez '
                  'avoir.',
            ),
        ],
        children: [
          // Raison de l'ouverture si elle interrompt une action.
          Text(
            widget.message ?? 'Combien y a-t-il dans le tiroir $moment ?',
            style: AppTypography.weight(
              AppTypography.label,
              widget.message == null ? 700 : 500,
            ).copyWith(color: AppColors.of(context).textPrimary),
          ),
          CashCountModeSelector(
            byDenomination: byDenomination,
            onChanged: (value) => changeCashCountMode(context, ref, value),
          ),
          if (byDenomination) ...[
            ?_resumeAction(),
            CashCountSection(isBill: true, count: _count, onChanged: setCount),
          ] else
            ..._total(),
        ],
      ),
    );
  }

  Widget? _resumeAction() {
    final last = ref.watch(lastClosingCountProvider).value;
    if (last == null) return null;
    final resumable = _resumable(last);
    if (resumable.total <= Decimal.zero || resumable == _count) return null;
    return Align(
      alignment: Alignment.centerLeft,
      child: QuickChoiceButton(
        label:
            'Reprendre le dernier comptage : ${formatAmount(resumable.total)}',
        isSelected: false,
        onTap: () => setState(() => _count = resumable),
      ),
    );
  }

  /// Mode « Total seulement ».
  List<Widget> _total() {
    final lastCounted = lastClosedSession(
      ref.watch(localCashSessionHistoryProvider).value,
    )?.countedAmount;
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          AmountInput(
            label: 'Fond de caisse',
            hint: '0',
            value: _amount,
            errorText: _amountError,
            large: true,
            onChanged: _setAmount,
          ),
          Text(
            'C’est l’argent gardé pour rendre la monnaie.',
            style: AppTypography.metaRegular.copyWith(
              fontSize: 14,
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
      ),
      if (lastCounted != null && lastCounted > Decimal.zero)
        Align(
          alignment: Alignment.centerLeft,
          child: QuickChoiceButton(
            label: 'Comme à la dernière clôture : ${formatAmount(lastCounted)}',
            isSelected: _amount == lastCounted,
            onTap: () => _setAmount(lastCounted),
          ),
        ),
    ];
  }

  Widget _note() => _showNote
      ? AppTextField(
          label: 'Commentaire (facultatif)',
          controller: _noteController,
          errorText: _noteError,
          maxLines: 2,
          maxLength: CashRegisterException.maxNoteLength,
          counterFrom: CashRegisterException.maxNoteLength - 100,
        )
      : Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _showNote = true),
            icon: const Icon(AppIcons.pencilSimple, size: 20),
            label: const Text('Ajouter un commentaire'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
          ),
        );
}
