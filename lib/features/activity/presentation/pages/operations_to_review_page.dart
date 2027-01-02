import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/widgets/index.dart';
import '../../../sales/providers/sales_di_providers.dart';
import '../../domain/entities/review_operation.dart';
import '../providers/activity_providers.dart';

/// « Opérations à vérifier » (propriétaire, gérant ; `activity.view`) :
/// opérations acceptées par le serveur mais faites hors ligne pendant que
/// les droits de leur auteur changeaient (désactivation, changement de
/// rôle, appareil révoqué). En ligne uniquement.
class OperationsToReviewPage extends ConsumerWidget {
  /// Crée la page.
  const OperationsToReviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(operationsToReviewProvider);
    return ShellPage(
      branch: ShellBranch.settings,
      title: 'Opérations à vérifier',
      body: switch (list) {
        AsyncData(:final value) when value.items.isEmpty => const EmptyState(
          icon: AppIcons.check,
          title: 'Rien à vérifier',
          message: 'Aucune opération n’attend votre contrôle.',
        ),
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(operationsToReviewProvider.future),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text(
                'Ces opérations ont été faites hors ligne pendant que les '
                'droits de leur auteur changeaient. Elles sont enregistrées ; '
                'vérifiez qu’elles sont légitimes.',
                style: AppTypography.body.copyWith(
                  color: AppColors.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              for (final operation in value.items)
                _ReviewRow(operation: operation),
              if (value.nextCursor != null) ...[
                const SizedBox(height: AppSpacing.md),
                const _LoadMoreButton(),
              ],
            ],
          ),
        ),
        AsyncError(:final error) => EmptyState(
          icon: AppIcons.warning,
          title: 'Chargement impossible',
          message: errorToFrench(error),
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(operationsToReviewProvider),
        ),
        _ => const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Align(
            alignment: Alignment.topCenter,
            child: SkeletonBox(height: 120),
          ),
        ),
      },
    );
  }
}

class _LoadMoreButton extends ConsumerStatefulWidget {
  const _LoadMoreButton();

  @override
  ConsumerState<_LoadMoreButton> createState() => _LoadMoreButtonState();
}

class _LoadMoreButtonState extends ConsumerState<_LoadMoreButton> {
  bool _loading = false;

  Future<void> _loadMore() async {
    setState(() => _loading = true);
    try {
      await ref.read(operationsToReviewProvider.notifier).loadMore();
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorToFrench(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => SecondaryButton(
    label: 'Voir plus',
    isLoading: _loading,
    onPressed: _loadMore,
  );
}

class _ReviewRow extends ConsumerWidget {
  const _ReviewRow({required this.operation});

  final ReviewOperation operation;

  static final _time = DateFormat('d MMM yyyy, HH:mm', 'fr_FR');

  /// Détail consultable : la vente si elle est sur ce téléphone, la session
  /// de caisse pour une ouverture ou une clôture.
  Future<void> _open(BuildContext context, WidgetRef ref) async {
    switch (operation.kind) {
      case ReviewOperationKind.sale:
        final sale = await ref
            .read(salesRepositoryProvider)
            .getSale(operation.id);
        if (sale == null || !context.mounted) return;
        unawaited(context.push(Routes.saleDetail, extra: sale));
      case ReviewOperationKind.cashOpen || ReviewOperationKind.cashClose:
        unawaited(
          context.push(
            Routes.cashSessionDetail.replaceFirst(':id', operation.id),
          ),
        );
      case ReviewOperationKind.saleReturn || ReviewOperationKind.cashMovement:
        return;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final memberId = operation.memberId;
    final author = memberId == null
        ? null
        : ref.watch(memberDisplayNameProvider(memberId)).value;
    final amount = operation.amount;
    final made = _time.format(operation.createdAt.toLocal());
    final received = _time.format(operation.receivedAt.toLocal());
    final opens = switch (operation.kind) {
      ReviewOperationKind.sale ||
      ReviewOperationKind.cashOpen ||
      ReviewOperationKind.cashClose => true,
      _ => false,
    };
    final isStacked = context.hasLargeText;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          operation.kind.label,
          style: AppTypography.bodyStrong.copyWith(color: colors.textPrimary),
        ),
        if (author != null)
          Text(
            author,
            style: AppTypography.meta.copyWith(color: colors.textPrimary),
          ),
        Text(
          'Faite le $made (heure du téléphone)\nReçue le $received',
          style: AppTypography.metaRegular.copyWith(
            color: colors.textSecondary,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
      ],
    );
    return MergeSemantics(
      child: Semantics(
        button: opens,
        child: InkWell(
          onTap: opens ? () => _open(context, ref) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            // Texte agrandi : le montant passe dessous, le texte garde sa place.
            child: Flex(
              direction: isStacked ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: isStacked ? AppSpacing.xs : AppSpacing.s12,
              children: [
                if (isStacked) details else Expanded(child: details),
                if (amount != null)
                  Text.rich(
                    amountSpan(
                      amount,
                      AppTypography.figureSmall.copyWith(
                        color: colors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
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
