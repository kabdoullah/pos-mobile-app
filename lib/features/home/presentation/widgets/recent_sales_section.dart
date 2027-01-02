import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../sales/domain/entities/payment_method_label.dart';
import '../../../sales/domain/entities/sale.dart';
import '../providers/home_providers.dart';

/// Dernières ventes du jour, avec accès à l'historique. Masquée tant qu'il n'y
/// a pas de vente (le résumé du jour le dit déjà).
class RecentSalesSection extends ConsumerWidget {
  /// Crée la section.
  const RecentSalesSection({
    required this.onSeeAll,
    this.compact = false,
    super.key,
  });

  /// Ouvre l'onglet Historique.
  final VoidCallback onSeeAll;

  /// Colonne de tablette : un chevron à droite remplace l'icône de gauche.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(recentSalesProvider).value;
    if (sales == null || sales.isEmpty) return const SizedBox.shrink();
    // Caissier (TD-6) : la liste ne montre que ses ventes.
    final own = ref.watch(salesScopeProvider) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          own ? 'Mes dernières ventes' : 'Dernières ventes',
          actionLabel: own ? 'Voir l’historique' : 'Voir tout',
          onAction: onSeeAll,
        ),
        for (final (index, sale) in sales.indexed) ...[
          if (index > 0) const Divider(height: 1),
          _SaleRow(sale: sale, compact: compact),
        ],
      ],
    );
  }
}

/// « Vente n° 52 », l'heure et le moyen de paiement ; le montant à droite.
class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale, required this.compact});

  final Sale sale;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Numéro 0 = pas encore attribué par le serveur : jamais affiché comme tel.
    final isSynced = sale.receiptNumber > 0;
    final amount = Text(
      formatAmount(sale.totalAmount),
      semanticsLabel: formatFcfa(sale.totalAmount),
      style: AppTypography.weight(AppTypography.body, 700).copyWith(
        color: colors.textPrimary,
        fontFeatures: AppTypography.tabularFigures,
      ),
    );
    final time = DateFormat.Hm('fr_FR').format(sale.createdAt.toLocal());
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.push(Routes.saleDetail, extra: sale),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                if (!compact) ...[
                  const IconTile(AppIcons.receipt),
                  const SizedBox(width: AppSpacing.s12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSynced
                            ? 'Vente n° ${sale.receiptNumber}'
                            : 'Vente en attente',
                        style: AppTypography.bodyStrong,
                      ),
                      Text(
                        '$time, ${sale.paymentMethod.label}',
                        style: AppTypography.metaRegular.copyWith(
                          color: colors.textSecondary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                      if (context.hasLargeText) amount,
                      if (!isSynced)
                        const StatusIndicator(
                          label: 'En attente de synchro',
                          tone: StatusTone.warning,
                        ),
                    ],
                  ),
                ),
                if (!context.hasLargeText) ...[
                  const SizedBox(width: AppSpacing.sm),
                  amount,
                ],
                if (compact)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.s12),
                    child: ExcludeSemantics(
                      child: Icon(
                        AppIcons.caretRight,
                        size: 20,
                        color: colors.textSecondary,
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
