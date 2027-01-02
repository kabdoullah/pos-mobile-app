import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/session/current_operator.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/widgets/code_entry_panel.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../../members/providers/members_di_providers.dart';
import '../../../sales/presentation/widgets/late_tap_guard.dart';
import '../../providers/cash_register_di_providers.dart';
import '../cash_session_labels.dart';
import '../pages/close_cash_session_page.dart';
import '../providers/cash_handover_provider.dart';
import 'handover_option.dart';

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
  final status = ref.read(authProvider).value;
  final operatorId = status is AuthAuthenticated ? status.member?.id : null;
  final opener = session.openedByMemberId;
  final openerName = opener == null
      ? null
      : (await ref.read(membersRepositoryProvider).findLocal(opener))
            ?.displayName;
  if (!context.mounted) return;
  final mine = opener != null && opener == operatorId;
  final canClose = ref.read(permissionsProvider).can(AppPermission.cashClose);
  final since = sessionOpenedSinceLabel(
    session.openedAt,
    ref.read(todayProvider),
  );
  final choice = await _showHandoverSheet(
    context,
    title: 'Passer la main',
    // Sans le montant : la personne qui clôture compte sans le connaître.
    message: mine
        ? 'La caisse est ouverte à votre nom, $since.'
        : openerName == null
        ? 'La caisse est ouverte $since.'
        : 'La caisse est ouverte au nom de $openerName, $since.',
    canDismiss: true,
    close: canClose
        ? (
            title: 'Clôturer et changer d’utilisateur',
            detail:
                'Vous comptez le tiroir. La personne suivante ouvrira sa '
                'propre caisse.',
          )
        : null,
    skip: (
      title: 'Changer sans clôturer',
      detail: mine
          ? 'La caisse reste ouverte à votre nom. Ce choix est noté dans '
                'l’activité.'
          : openerName == null
          ? 'La caisse reste ouverte. Ce choix est noté dans l’activité.'
          : 'La caisse reste ouverte au nom de $openerName. Ce choix est '
                'noté dans l’activité.',
    ),
    cancelLabel: 'Annuler',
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
    final name = member?.displayName;
    final auth = ref.read(authProvider).value;
    final me = auth is AuthAuthenticated ? auth.member?.displayName : null;
    final permissions = ref.read(permissionsProvider);
    final theirs = name == null ? 'la caisse' : _cashOf(name);
    final since = sessionOpenedSinceLabel(
      proposal.session.openedAt,
      ref.read(todayProvider),
    );
    final choice = await _showHandoverSheet(
      context,
      title: me == null
          ? '${unlockGreeting(clock.now())}, $theirs est ouverte'
          : '${unlockGreeting(clock.now())} $me, $theirs est ouverte',
      message:
          'Ouverte $since. Facultatif : vous pouvez aussi vendre dans '
          '${name == null ? 'cette' : 'sa'} caisse.',
      close:
          permissions.can(AppPermission.cashClose) &&
              permissions.can(AppPermission.cashOpen)
          ? (
              title: 'Clôturer et ouvrir ma caisse',
              detail:
                  'Vous comptez son tiroir, puis ouvrez le vôtre avec votre '
                  'fond.',
            )
          : null,
      skip: (
        title: name == null
            ? 'Continuer dans cette caisse'
            : 'Continuer dans sa caisse',
        detail: name == null
            ? 'Vos ventes s’ajoutent à cette caisse. Ce choix est noté dans '
                  'l’activité.'
            : 'Vos ventes s’ajoutent à $theirs. Ce choix est noté dans '
                  'l’activité.',
      ),
      cancelLabel: 'Ce n’est pas mon profil',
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

/// « la caisse d'Abou », « la caisse de Koffi ».
String _cashOf(String name) {
  final vowel = RegExp('^[aeiouyàâéèêëîïôûAEIOUYÀÂÉÈÊËÎÏÔÛHh]').hasMatch(name);
  return vowel ? 'la caisse d’$name' : 'la caisse de $name';
}

/// Un choix de la feuille : son titre et ce qu'il entraîne.
typedef _Option = ({String title, String detail});

/// [canDismiss] : la feuille se ferme aussi par sa croix. Au déverrouillage,
/// fermer veut dire « Ce n'est pas mon profil » : le bouton le dit.
Future<HandoverChoice?> _showHandoverSheet(
  BuildContext context, {
  required String title,
  required String message,
  required _Option? close,
  required _Option skip,
  required String cancelLabel,
  bool canDismiss = false,
}) {
  return showAppSheet<HandoverChoice>(
    context: context,
    // Un choix explicite : « Changer sans clôturer » est journalisé.
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _HandoverSheet(
      title: title,
      message: message,
      close: close,
      skip: skip,
      cancelLabel: cancelLabel,
      canDismiss: canDismiss,
    ),
  );
}

class _HandoverSheet extends StatelessWidget {
  const _HandoverSheet({
    required this.title,
    required this.message,
    required this.close,
    required this.skip,
    required this.cancelLabel,
    required this.canDismiss,
  });

  final String title;
  final String message;
  final _Option? close;
  final _Option skip;
  final String cancelLabel;
  final bool canDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final close = this.close;
    void choose(HandoverChoice choice) => popOnce(context, choice);
    void cancel() => choose(HandoverChoice.cancel);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) cancel();
      },
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          // Le second appui d'un double appui ne choisit rien.
          child: LateTapGuard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                if (canDismiss)
                  AppSheetHeader(title: title, onClose: cancel)
                else
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: AppTypography.dialogTitle.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                Text(
                  message,
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (close != null)
                  HandoverOption(
                    icon: AppIcons.lockSimple,
                    title: close.title,
                    detail: close.detail,
                    onTap: () => choose(HandoverChoice.closeAndReopen),
                  ),
                HandoverOption(
                  icon: AppIcons.users,
                  title: skip.title,
                  detail: skip.detail,
                  onTap: () => choose(HandoverChoice.skip),
                ),
                TextButton(onPressed: cancel, child: Text(cancelLabel)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
