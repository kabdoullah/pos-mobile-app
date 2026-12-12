import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/session/current_operator.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../members/providers/members_di_providers.dart';
import '../pages/close_cash_session_page.dart';
import '../providers/cash_handover_provider.dart';
import '../../providers/cash_register_di_providers.dart';

/// Choix de la feuille de passation (TD-5).
enum HandoverChoice {
  /// Clôturer la caisse en cours, puis en ouvrir une nouvelle.
  closeAndReopen,

  /// Garder la caisse en cours (journalisé).
  skip,

  /// Ne rien faire.
  cancel,
}

/// « Changer d'utilisateur » : sans caisse ouverte, le choix du profil
/// s'affiche aussitôt. Avec une caisse ouverte, la passation est proposée
/// au sortant (TD-5) : clôturer pour que chacun réponde de son tiroir,
/// continuer sans passation, ou annuler.
Future<void> startOperatorSwitch(BuildContext context, WidgetRef ref) async {
  final auth = ref.read(authProvider.notifier);
  // Lu au dépôt : le provider de la caisse active est auto-dispose et serait
  // libéré pendant l'attente.
  final session = await ref
      .read(cashRegisterRepositoryProvider)
      .watchActiveSession()
      .first;
  if (session == null) {
    await auth.switchOperator();
    return;
  }
  if (!context.mounted) return;
  final canClose = ref.read(permissionsProvider).can(AppPermission.cashClose);
  final choice = await _showHandoverSheet(
    context,
    title: 'La caisse est ouverte',
    message:
        'Clôturez-la avant de passer la main : chacun répond ainsi de son '
        'propre tiroir, et la personne suivante ouvre sa caisse avec son '
        'fond.',
    canClose: canClose,
  );
  if (!context.mounted) return;
  switch (choice) {
    case HandoverChoice.closeAndReopen:
      unawaited(
        context.push(
          '${Routes.cashClose}?then=${CloseFollowUp.switchOperator.query}',
        ),
      );
    case HandoverChoice.skip:
      ref
          .read(cashHandoverProvider.notifier)
          .planSkip(
            session.id,
            outgoingMemberId: ref.read(currentOperatorProvider)?.memberId,
          );
      await auth.switchOperator();
    case HandoverChoice.cancel || null:
      return;
  }
}

/// Propose la passation au membre qui vient de déverrouiller quand la
/// caisse ouverte appartient à un autre membre ([CashHandover]).
class HandoverGate extends ConsumerStatefulWidget {
  /// Enveloppe [child] (le shell principal).
  const HandoverGate({required this.child, super.key});

  /// Contenu affiché.
  final Widget child;

  @override
  ConsumerState<HandoverGate> createState() => _HandoverGateState();
}

class _HandoverGateState extends ConsumerState<HandoverGate> {
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    // Proposition arrivée avant l'affichage du shell.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_propose(ref.read(cashHandoverProvider)));
    });
  }

  Future<void> _propose(HandoverProposal? proposal) async {
    if (proposal == null || _showing) return;
    _showing = true;
    try {
      await _ask(proposal);
    } finally {
      _showing = false;
    }
  }

  Future<void> _ask(HandoverProposal proposal) async {
    final handover = ref.read(cashHandoverProvider.notifier);
    final opener = proposal.session.openedByMemberId;
    final member = opener == null
        ? null
        : await ref.read(membersRepositoryProvider).findLocal(opener);
    if (!mounted) return;
    final name = member?.displayName ?? 'un autre membre';
    final permissions = ref.read(permissionsProvider);
    final choice = await _showHandoverSheet(
      context,
      title: 'Caisse ouverte par $name',
      message:
          'Clôturez-la et ouvrez la vôtre pour répondre seulement de votre '
          'tiroir. Sinon, vous continuez dans la caisse de $name.',
      canClose:
          permissions.can(AppPermission.cashClose) &&
          permissions.can(AppPermission.cashOpen),
    );
    if (!mounted) return;
    switch (choice) {
      case HandoverChoice.closeAndReopen:
        handover.closing();
        unawaited(
          context.push(
            '${Routes.cashClose}?then=${CloseFollowUp.reopen.query}',
          ),
        );
      case HandoverChoice.skip:
        await handover.skip();
      case HandoverChoice.cancel || null:
        // Ce n'était pas le bon profil : retour au choix.
        handover.dismiss();
        await ref.read(authProvider.notifier).switchOperator();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(cashHandoverProvider, (_, next) => unawaited(_propose(next)));
    return widget.child;
  }
}

Future<HandoverChoice?> _showHandoverSheet(
  BuildContext context, {
  required String title,
  required String message,
  required bool canClose,
}) => showModalBottomSheet<HandoverChoice>(
  context: context,
  isScrollControlled: true,
  // Un choix explicite : « Continuer sans passation » est journalisé.
  isDismissible: false,
  enableDrag: false,
  useRootNavigator: true,
  builder: (_) =>
      _HandoverSheet(title: title, message: message, canClose: canClose),
);

class _HandoverSheet extends StatelessWidget {
  const _HandoverSheet({
    required this.title,
    required this.message,
    required this.canClose,
  });

  final String title;
  final String message;
  final bool canClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    void choose(HandoverChoice choice) => Navigator.of(context).pop(choice);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) choose(HandoverChoice.cancel);
      },
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: AppTypography.sectionTitle),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppTypography.body.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (canClose) ...[
                PrimaryButton(
                  label: 'Clôturer et rouvrir',
                  onPressed: () => choose(HandoverChoice.closeAndReopen),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              SecondaryButton(
                label: 'Continuer sans passation',
                onPressed: () => choose(HandoverChoice.skip),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => choose(HandoverChoice.cancel),
                child: const Text('Annuler'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
