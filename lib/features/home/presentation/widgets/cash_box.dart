import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../cash_register/domain/entities/cash_session.dart';
import '../../../cash_register/presentation/cash_session_labels.dart';
import '../../../cash_register/presentation/providers/cash_register_providers.dart';
import '../providers/home_providers.dart';

/// État de la caisse, en deux lignes. Tout le bloc ouvre « Ma caisse », où se
/// font les entrées, les sorties et la clôture.
class CashBox extends ConsumerWidget {
  /// Crée le bloc.
  const CashBox({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeCashSessionProvider);
    if (!session.hasValue && !session.hasError) {
      return const SkeletonBox(height: 56, radius: AppSpacing.radiusKey);
    }
    if (session.hasError) return const _Box(title: 'Caisse indisponible');
    final open = session.value;
    return open == null ? const _ClosedBox() : _OpenBox(session: open);
  }
}

class _OpenBox extends ConsumerWidget {
  const _OpenBox({required this.session});

  final CashSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final summary = ref.watch(cashSummaryProvider(session.id));
    final expected = summary.value?.expectedAmount;
    if (expected == null && !summary.hasError) {
      return const SkeletonBox(height: 56, radius: AppSpacing.radiusKey);
    }
    final drawer = expected == null
        ? 'Solde indisponible'
        : '${formatFcfa(expected)} dans le tiroir';
    final today = ref.watch(todayProvider);
    final since = sessionOpenedSinceLabel(session.openedAt, today);

    // Caisse oubliée la veille : on le dit, et la clôture passe devant.
    if (isOpenedBeforeToday(session.openedAt, today)) {
      final canClose = ref
          .watch(permissionsProvider)
          .can(AppPermission.cashClose);
      return _Box(
        title: 'Caisse non clôturée',
        titleColor: colors.warning,
        detail: '$drawer, ouverte $since',
        action: canClose
            ? TextButton(
                onPressed: () => context.push(Routes.cashClose),
                child: const Text('Clôturer'),
              )
            : null,
      );
    }
    return _Box(
      title: drawer,
      titleColor: expected != null && expected < Decimal.zero
          ? colors.error
          : null,
      detail: switch (_otherOpener(ref)) {
        null => 'Caisse ouverte $since',
        final opener =>
          '${_sessionOf(ref.watch(memberDisplayNameProvider(opener)).value)}, '
              'ouverte $since',
      },
    );
  }

  /// Membre qui a ouvert la session, s'il n'est pas l'opérateur courant.
  String? _otherOpener(WidgetRef ref) {
    final opener = session.openedByMemberId;
    if (opener == null) return null;
    final auth = ref.watch(authProvider).value;
    final me = auth is AuthAuthenticated ? auth.member?.id : null;
    return opener == me ? null : opener;
  }

  /// « Session d'Awa » : on vend dans la caisse d'un autre.
  static String _sessionOf(String? name) => name == null
      ? 'Session d’un autre membre'
      : RegExp('^[aeiouyàâéèêëîïôûAEIOUYÀÂÉÈÊËÎÏÔÛHh]').hasMatch(name)
      ? 'Session d’$name'
      : 'Session de $name';
}

class _ClosedBox extends ConsumerWidget {
  const _ClosedBox();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = lastClosedSession(
      ref.watch(localCashSessionHistoryProvider).value,
    );
    return _Box(
      title: 'Caisse fermée',
      detail: last == null ? null : 'Clôturée ${closureLabel(last.closedAt!)}',
      actionLabel: null,
    );
  }
}

/// Deux lignes de texte et un lien. Sans [action], « Gérer » n'est qu'un
/// repère : c'est tout le bloc qui répond.
class _Box extends StatelessWidget {
  const _Box({
    required this.title,
    this.titleColor,
    this.detail,
    this.action,
    this.actionLabel = 'Gérer',
  });

  final String title;
  final Color? titleColor;
  final String? detail;
  final Widget? action;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final detail = this.detail;
    final actionLabel = this.actionLabel;
    return Material(
      color: colors.surfaceSunken,
      borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.cashRegister),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 6, action == null ? 14 : 2, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTypography.weight(AppTypography.body, 800)
                            .copyWith(
                              color: titleColor ?? colors.textPrimary,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                      ),
                      if (detail != null)
                        Text(
                          detail,
                          style: AppTypography.metaRegular.copyWith(
                            color: colors.textSecondary,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                if (action case final action?)
                  action
                else if (actionLabel != null)
                  Text(
                    actionLabel,
                    style: AppTypography.label.copyWith(
                      color: colors.actionText,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « aujourd'hui à 19:30 », « hier à 19:30 » ou « le 3 novembre à 19:30 ».
String closureLabel(DateTime closedAt, {DateTime? now}) {
  final local = closedAt.toLocal();
  final today = now ?? clock.now();
  final day = DateTime(local.year, local.month, local.day);
  final days = DateTime(
    today.year,
    today.month,
    today.day,
  ).difference(day).inDays;
  final time = DateFormat.Hm('fr_FR').format(local);
  return switch (days) {
    0 => 'aujourd’hui à $time',
    1 => 'hier à $time',
    _ => 'le ${DateFormat('d MMMM', 'fr_FR').format(local)} à $time',
  };
}
