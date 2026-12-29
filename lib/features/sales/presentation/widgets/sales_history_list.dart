import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/widgets/require_permission.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sale_item_brief.dart';
import '../providers/sales_period.dart';
import '../providers/sales_providers.dart';
import 'sale_tile.dart';

/// Ventes de la période, groupées par jour, sous les bandeaux qui les
/// concernent.
class SalesHistoryList extends StatelessWidget {
  /// Crée la liste.
  const SalesHistoryList({
    required this.sales,
    required this.items,
    required this.query,
    required this.isLimited,
    required this.selectedId,
    required this.isCompact,
    required this.margin,
    required this.onOpen,
    super.key,
  });

  /// Ventes qui correspondent à la recherche.
  final List<Sale> sales;

  /// Articles par vente.
  final Map<String, List<SaleItemBrief>> items;

  /// Recherche en cours.
  final String query;

  /// La formule cache les ventes les plus anciennes de la période.
  final bool isLimited;

  /// Vente dont le détail est affiché à côté ; `null` = aucune.
  final String? selectedId;

  /// Téléphone en paysage : pas de titre pour une seule journée.
  final bool isCompact;

  /// Marge à gauche et à droite.
  final double margin;

  /// Ouvre une vente.
  final ValueChanged<Sale> onOpen;

  @override
  Widget build(BuildContext context) {
    final days = groupSalesByDay(sales);
    final hasHeaders = !isCompact || days.length > 1;
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          sliver: SliverList.list(
            children: [
              if (isLimited) const LimitedHistoryNotice(),
              OfflineSalesNotice(
                pendingCount: sales.where((s) => s.receiptNumber <= 0).length,
              ),
            ],
          ),
        ),
        if (sales.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Aucune vente ne correspond à « $query ».',
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: AppColors.of(context).textSecondary,
                ),
              ),
            ),
          ),
        for (final (:day, sales: daySales) in days) ...[
          if (hasHeaders)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margin, AppSpacing.sm, margin, 0),
              sliver: SliverToBoxAdapter(
                child: _DayHeader(day: day, sales: daySales),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: margin - SaleTile.overhang,
            ),
            sliver: SliverList.builder(
              itemCount: daySales.length,
              itemBuilder: (context, index) {
                final sale = daySales[index];
                return SaleTile(
                  key: ValueKey(sale.id),
                  sale: sale,
                  items: items[sale.id] ?? const [],
                  isSelected: sale.id == selectedId,
                  onTap: () => onOpen(sale),
                );
              },
            ),
          ),
        ],
        // La dernière vente s'arrête au-dessus de la barre d'onglets de
        // l'iPhone.
        SliverToBoxAdapter(
          child: SizedBox(
            height: AppSpacing.md + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}

/// « Aujourd'hui », « Hier » ou la date, avec le nombre de ventes et leur
/// total.
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.sales});

  final DateTime day;
  final List<Sale> sales;

  @override
  Widget build(BuildContext context) {
    final totals = salesTotals(sales);
    final label = switch (periodLabel(DateTimeRange(start: day, end: day))) {
      "Aujourd'hui" => 'Aujourd’hui',
      'Hier' => 'Hier',
      _ => toBeginningOfSentenceCase(
        DateFormat('EEEE d MMMM', 'fr_FR').format(day),
        'fr_FR',
      ),
    };
    return SectionHeader(
      label,
      trailing:
          '${totals.count} ${totals.count <= 1 ? 'vente' : 'ventes'}, '
          '${formatAmount(totals.total)}',
    );
  }
}

/// Pas de réseau : ce qui attend de partir n'est pas perdu.
class OfflineSalesNotice extends ConsumerWidget {
  /// Crée le bandeau.
  const OfflineSalesNotice({required this.pendingCount, super.key});

  /// Ventes affichées qui attendent la connexion.
  final int pendingCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isOnlineProvider).value ?? true) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: NoticeBanner(
        icon: AppIcons.cloudSlash,
        title: 'Pas de réseau',
        message: switch (pendingCount) {
          0 => 'Vos ventes restent enregistrées sur ce téléphone.',
          1 => '1 vente partira au retour de la connexion.',
          _ => '$pendingCount ventes partiront au retour de la connexion.',
        },
      ),
    );
  }
}

/// Formule gratuite : 30 derniers jours seulement (ADR-0017). Les ventes plus
/// anciennes restent sur l'appareil, elles ne sont pas affichées.
class LimitedHistoryNotice extends StatelessWidget {
  /// Crée le bandeau.
  const LimitedHistoryNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: const EdgeInsets.only(left: 14, right: AppSpacing.xs),
      constraints: const BoxConstraints(minHeight: 52),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Historique limité aux 30 derniers jours.',
                style: AppTypography.meta.copyWith(color: colors.textPrimary),
              ),
            ),
          ),
          RequirePermission(
            permission: AppPermission.subscriptionManage,
            child: TextButton(
              onPressed: () => context.push(Routes.subscription),
              child: const Text('Tout voir'),
            ),
          ),
        ],
      ),
    );
  }
}
