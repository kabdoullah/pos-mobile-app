import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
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
  Widget build(BuildContext context, WidgetRef ref) {
    final operations = ref.watch(rejectedOperationsProvider);
    return AppScaffold(
      title: 'Opérations refusées',
      body: switch (operations) {
        AsyncData(:final value) when value.isEmpty => const EmptyState(
          icon: Icons.check_circle_outline,
          title: 'Aucune opération refusée',
          message: 'Toutes les opérations de ce téléphone ont été acceptées.',
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(
              'Le serveur ne les a pas enregistrées et ne les reprendra pas. '
              'Elles restent sur ce téléphone.',
              style: AppTypography.body.copyWith(
                color: AppColors.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FlatList(
              children: [
                for (final operation in value)
                  _RejectedOperationRow(operation: operation),
              ],
            ),
          ],
        ),
        AsyncError() => const EmptyState(
          icon: Icons.error_outline,
          title: 'Lecture impossible',
          message: 'Les opérations refusées n’ont pas pu être lues.',
        ),
        _ => const Center(child: AppLoadingIndicator()),
      },
    );
  }
}

class _RejectedOperationRow extends StatelessWidget {
  const _RejectedOperationRow({required this.operation});

  final RejectedOperation operation;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final amount = operation.amount;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(operation.typeLabel, style: AppTypography.body),
                const SizedBox(height: AppSpacing.xs),
                StatusIndicator(
                  label: operation.reasonLabel,
                  tone: StatusTone.error,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  DateFormat(
                    'd MMM yyyy, HH:mm',
                    'fr_FR',
                  ).format(operation.createdAt),
                  style: AppTypography.meta.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (amount != null)
            AmountDisplay(amount: amount, size: AmountSize.small),
        ],
      ),
    );
  }
}
