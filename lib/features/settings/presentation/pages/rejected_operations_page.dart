import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/sync/rejected_operation.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/widgets/index.dart';

/// « Opérations refusées » (propriétaire) : ce que le serveur a refusé
/// définitivement — membre désactivé, rôle insuffisant, appareil inconnu…
/// Ces opérations ne sont jamais renvoyées ; elles restent sur ce téléphone.
class RejectedOperationsPage extends ConsumerWidget {
  /// Crée la page.
  const RejectedOperationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ShellPage(
    branch: ShellBranch.settings,
    title: 'Opérations refusées',
    body: switch (ref.watch(rejectedOperationsProvider)) {
      AsyncData(:final value) when value.isEmpty => const EmptyState(
        icon: AppIcons.check,
        title: 'Aucune opération refusée',
        message: 'Toutes les opérations de ce téléphone ont été acceptées.',
      ),
      AsyncData(:final value) => ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          const NoticeBanner(
            tone: StatusTone.warning,
            title: 'À vérifier avec votre cahier',
            message:
                'Le serveur ne les a pas enregistrées et ne les reprendra pas. '
                'Elles restent sur ce téléphone.',
          ),
          const SizedBox(height: 14),
          for (final operation in value) _RejectedRow(operation: operation),
        ],
      ),
      AsyncError() => const EmptyState(
        icon: AppIcons.warning,
        title: 'Lecture impossible',
        message: 'Les opérations refusées n’ont pas pu être lues.',
      ),
      _ => const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Align(
          alignment: Alignment.topCenter,
          child: SkeletonBox(height: 100),
        ),
      ),
    },
  );
}

class _RejectedRow extends StatelessWidget {
  const _RejectedRow({required this.operation});

  final RejectedOperation operation;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final amount = operation.amount;
    final at = DateFormat(
      'd MMM yyyy, HH:mm',
      'fr_FR',
    ).format(operation.createdAt);
    return IconRow(
      leading: IconTile(
        switch (operation.entityType) {
          'sale' => AppIcons.money,
          'sale_return' => AppIcons.arrowUUpLeft,
          'cash_movement' => AppIcons.arrowsDownUp,
          'cash_session_open' || 'cash_session_close' => AppIcons.lockSimple,
          _ => AppIcons.clock,
        },
        size: 44,
        color: colors.onErrorSubtle,
        background: colors.errorSubtle,
      ),
      title: amount == null
          ? operation.typeLabel
          : '${operation.typeLabel}, ${formatFcfa(amount)}',
      subtitle: '$at\n${operation.reasonLabel}',
      minHeight: 84,
    );
  }
}
