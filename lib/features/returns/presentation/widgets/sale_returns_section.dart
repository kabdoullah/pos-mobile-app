import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';
import '../../domain/entities/return_labels.dart';
import '../../domain/entities/sale_return.dart';
import '../providers/returns_providers.dart';

/// Retours déjà enregistrés sur une vente ; rien s'il n'y en a pas.
class SaleReturnsSection extends ConsumerWidget {
  /// Crée une [SaleReturnsSection].
  const SaleReturnsSection({required this.sale, super.key});

  /// Vente concernée.
  final Sale sale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final returns = ref.watch(saleReturnsProvider(sale.id)).value ?? const [];
    final lines = ref.watch(returnableLinesProvider(sale)).value ?? const [];
    final canReturn = ref
        .watch(permissionsProvider)
        .can(AppPermission.returnsCreate);
    final names = {for (final l in lines) l.saleItemId: l.productName};
    // Sans numéro, le serveur ne connaît pas encore la vente.
    final mustWait = canReturn && lines.isNotEmpty && sale.receiptNumber <= 0;
    if (returns.isEmpty && !mustWait) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (returns.isNotEmpty) const SectionHeader('Retours'),
          for (final saleReturn in returns)
            _ReturnTile(saleReturn: saleReturn, names: names),
          if (mustWait)
            const NoticeBanner(
              icon: AppIcons.clock,
              message: 'Retour possible après synchronisation de la vente.',
            ),
        ],
      ),
    );
  }
}

/// « Retourner des articles », fixé en bas du détail d'une vente tant qu'il
/// reste quelque chose à rendre.
class ReturnArticlesBar extends ConsumerWidget {
  /// Crée la barre.
  const ReturnArticlesBar({
    required this.sale,
    this.margin = AppSpacing.md,
    this.isCompact = false,
    this.onReturn,
    super.key,
  });

  /// Vente concernée.
  final Sale sale;

  /// Marge de gauche et de droite de l'écran.
  final double margin;

  /// Téléphone en paysage : touche moins haute.
  final bool isCompact;

  /// Ouvre le retour ; `null` = dans une page.
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(returnableLinesProvider(sale)).value ?? const [];
    final canReturn =
        sale.receiptNumber > 0 &&
        lines.any((l) => l.returnableQuantity > 0) &&
        ref.watch(permissionsProvider).can(AppPermission.returnsCreate);
    if (!canReturn) {
      // Rien ne reste caché sous la barre d'onglets de l'iPhone.
      return SizedBox(height: MediaQuery.paddingOf(context).bottom);
    }
    return BottomActionBar(
      margin: margin,
      child: TourTarget(
        stop: TourStop.returnItems,
        child: SecondaryButton(
          label: 'Retourner des articles',
          icon: AppIcons.arrowUUpLeft,
          height: isCompact ? 54 : 58,
          onPressed: () async {
            if (!await requireFeature(context, ref, PlanFeature.returns) ||
                !context.mounted) {
              return;
            }
            if (onReturn case final onReturn?) {
              onReturn();
            } else {
              unawaited(context.push(Routes.saleReturn, extra: sale));
            }
          },
        ),
      ),
    );
  }
}

/// Un retour : numéro, date, montant, statut de synchro et articles.
class _ReturnTile extends StatelessWidget {
  const _ReturnTile({required this.saleReturn, required this.names});

  final SaleReturn saleReturn;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final meta = AppTypography.metaRegular.copyWith(
      color: colors.textSecondary,
    );
    final strong = AppTypography.bodyStrong.copyWith(
      color: colors.textPrimary,
      fontFeatures: AppTypography.tabularFigures,
    );
    final r = saleReturn;
    final (String status, StatusTone tone) = switch (r.syncStatus) {
      ReturnSyncStatus.synced => ('Synchronisé', StatusTone.success),
      ReturnSyncStatus.pending => ('En attente de synchro', StatusTone.warning),
      ReturnSyncStatus.rejected => (
        returnRejectionMessage(r.rejectionCode),
        StatusTone.error,
      ),
    };
    final date = DateFormat(
      'd MMM, HH:mm',
      'fr_FR',
    ).format(r.createdAt.toLocal());

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s12,
              children: [
                Expanded(
                  child: Text(
                    r.returnNumber > 0
                        ? 'Retour n° ${r.returnNumber}'
                        : 'Retour, numéro à venir',
                    style: strong,
                  ),
                ),
                Text('− ${formatFcfa(r.refundAmount)}', style: strong),
              ],
            ),
            Text(
              '$date, ${r.reason.label}, ${r.refundMethod.label}',
              style: meta,
            ),
            for (final line in r.lines)
              Text(
                '${line.quantity} × ${names[line.saleItemId] ?? 'Article'}, '
                '${line.restocked ? 'remis en stock' : line.condition.label.toLowerCase()}',
                style: meta.copyWith(color: colors.textPrimary),
              ),
            StatusIndicator(label: status, tone: tone, wrap: true),
          ],
        ),
      ),
    );
  }
}
