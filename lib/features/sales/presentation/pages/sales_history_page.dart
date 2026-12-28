import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/payment_method_label.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sale_item_brief.dart';
import '../providers/sales_providers.dart';
import 'date_range_filter_sheet.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/widgets/require_permission.dart';
import '../../../home/presentation/providers/home_providers.dart';

/// Période de l'historique, choisie par onglet.
enum _Period { today, yesterday, week, month, custom }

/// Onglet Historique : période en onglets (Aujourd'hui, Hier, 7 jours, Ce
/// mois-ci, Dates), recherche par montant ou n° de reçu, ventes groupées par
/// jour avec le total du jour, statut de synchro en point + mot.
class SalesHistoryPage extends ConsumerStatefulWidget {
  /// Crée l'onglet Historique.
  const SalesHistoryPage({super.key});

  @override
  ConsumerState<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends ConsumerState<SalesHistoryPage> {
  _Period _period = _Period.today;

  /// Dates choisies, pour [_Period.custom] seulement : les autres périodes
  /// suivent le jour courant (l'onglet peut rester ouvert après minuit).
  DateTimeRange? _customRange;
  final _searchController = TextEditingController();
  String _query = '';
  bool _wasActive = false;

  /// Quitter l'onglet efface la recherche : oubliée, elle cacherait les
  /// nouvelles ventes au retour. Ouvrir une vente ne quitte pas l'onglet.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isActive =
        ActiveShellBranch.maybeOf(context) == ShellBranch.salesHistory;
    if (_wasActive && !isActive) {
      _searchController.clear();
      _query = '';
    }
    _wasActive = isActive;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static DateTimeRange _rangeFor(_Period period, DateTime today) {
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    return switch (period) {
      _Period.yesterday => DateTimeRange(start: yesterday, end: yesterday),
      _Period.week => DateTimeRange(
        start: DateTime(today.year, today.month, today.day - 6),
        end: today,
      ),
      _Period.month => DateTimeRange(
        start: DateTime(today.year, today.month),
        end: today,
      ),
      _Period.today ||
      _Period.custom => DateTimeRange(start: today, end: today),
    };
  }

  /// Dates affichées quand le jour courant est [today].
  DateTimeRange _rangeAt(DateTime today) => switch ((_period, _customRange)) {
    (_Period.custom, final custom?) => custom,
    _ => _rangeFor(_period, today),
  };

  Future<void> _select(_Period period) async {
    if (period != _Period.custom) {
      setState(() => _period = period);
      return;
    }
    final today = ref.read(todayProvider);
    final picked = await showAppSheet<DateTimeRange>(
      context: context,
      builder: (_) => DateRangeFilterSheet(initialRange: _rangeAt(today)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customRange = picked;
      // Une plage qui correspond à un onglet l'active.
      _period = _Period.values.firstWhere(
        (p) => p != _Period.custom && _rangeFor(p, today) == picked,
        orElse: () => _Period.custom,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Recalculée au changement de jour.
    final today = ref.watch(todayProvider);
    final range = _rangeAt(today);
    // Formule gratuite : 30 derniers jours seulement (ADR-0017). Les ventes
    // plus anciennes restent sur l'appareil, elles ne sont pas affichées.
    final floor = ref.watch(entitlementsProvider).historyStart(clock.now());
    final limited = floor != null && range.start.isBefore(floor);
    final start = limited ? floor : range.start;
    final provider = salesHistoryProvider(startDate: start, endDate: range.end);
    final salesAsync = ref.watch(provider);
    // Articles par vente : résumé de chaque ligne et recherche par produit.
    // Absents (chargement, erreur) : la liste s'affiche quand même.
    final items =
        ref
            .watch(
              salesHistoryItemsProvider(startDate: start, endDate: range.end),
            )
            .value ??
        const <String, List<SaleItemBrief>>{};
    final isSingleDay = DateUtils.isSameDay(range.start, range.end);
    // Caissier (TD-6) : ses ventes du jour seulement, sans choix de période
    // (les providers ramènent la plage à aujourd'hui).
    final ownOnly = ref.watch(salesScopeProvider) != null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.md,
        title: const Text('Historique'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: OfflineStatusIndicator(),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: AppSearchBar(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              hintText: 'Produit, montant ou n° de reçu',
            ),
          ),
          if (ownOnly)
            const OverlineHeader('Mes ventes du jour')
          else
            FilterKeys<_Period>(
              filters: [
                (value: _Period.today, label: 'Aujourd’hui'),
                (value: _Period.yesterday, label: 'Hier'),
                (value: _Period.week, label: '7 jours'),
                (value: _Period.month, label: 'Ce mois-ci'),
                (
                  value: _Period.custom,
                  label: _period == _Period.custom
                      ? periodLabel(range)
                      : 'Dates',
                ),
              ],
              selected: _period,
              onSelected: _select,
            ),
          if (limited)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Historique limité aux 30 derniers jours.',
                      style: AppTypography.meta.copyWith(
                        color: colors.textSecondary,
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
            ),
          Expanded(
            child: salesAsync.when(
              loading: () => ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  SkeletonBox(height: 56),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(height: 56),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(height: 56),
                ],
              ),
              error: (_, _) => EmptyState(
                icon: Icons.error_outline,
                title: 'Impossible de charger les ventes',
                message: 'Réessayez dans un instant.',
                actionLabel: 'Réessayer',
                onAction: () => ref.invalidate(provider),
              ),
              data: (sales) {
                if (sales.isEmpty) {
                  return _EmptyPeriod(
                    period: ownOnly ? _Period.today : _period,
                    onSelect: ownOnly ? null : _select,
                  );
                }
                final visible = searchSales(sales, _query, items: items);
                final totals = salesTotals(visible);
                return CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    if (isSingleDay)
                      SliverToBoxAdapter(
                        child: _TotalsLine(
                          count: totals.count,
                          total: formatFcfa(totals.total),
                        ),
                      ),
                    if (visible.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Text(
                            'Aucune vente ne correspond à « $_query ».',
                            textAlign: TextAlign.center,
                            style: AppTypography.body.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    // Plusieurs jours : un sur-titre par jour avec son total,
                    // puis ses ventes à plat ; construit à la demande.
                    for (final group in groupSalesByDay(visible)) ...[
                      if (!isSingleDay)
                        SliverToBoxAdapter(
                          child: _DayHeader(day: group.day, sales: group.sales),
                        ),
                      SliverList.builder(
                        itemCount: group.sales.length,
                        itemBuilder: (context, index) => DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            border: Border(
                              top: index == 0
                                  ? BorderSide(color: colors.border)
                                  : BorderSide.none,
                              bottom: BorderSide(color: colors.border),
                            ),
                          ),
                          child: ColoredBox(
                            color: colors.surface,
                            child: _SaleTile(
                              sale: group.sales[index],
                              items: items[group.sales[index].id] ?? const [],
                            ),
                          ),
                        ),
                      ),
                    ],
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height:
                            AppSpacing.xl +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// « 3 ventes » et le total de la période, au-dessus de la liste.
class _TotalsLine extends StatelessWidget {
  const _TotalsLine({required this.count, required this.total});

  final int count;
  final String total;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm + AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count <= 1 ? '$count vente' : '$count ventes',
              style: AppTypography.metaRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Text(
            total,
            style: AppTypography.bodyStrong.copyWith(
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sur-titre de jour (période sur plusieurs jours) : « Aujourd'hui »,
/// « Hier · mardi 10 » ou la date, avec le nombre de ventes et le total.
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.sales});

  final DateTime day;
  final List<Sale> sales;

  @override
  Widget build(BuildContext context) {
    final totals = salesTotals(sales);
    final count = totals.count <= 1
        ? '${totals.count} vente'
        : '${totals.count} ventes';
    final label = switch (periodLabel(DateTimeRange(start: day, end: day))) {
      "Aujourd'hui" => 'Aujourd’hui',
      'Hier' => 'Hier · ${DateFormat('EEEE d', 'fr_FR').format(day)}',
      _ => DateFormat('EEEE d MMMM', 'fr_FR').format(day),
    };
    return OverlineHeader(
      label,
      trailing: '$count · ${formatFcfa(totals.total)}',
    );
  }
}

/// Une vente : n° et heure, montant, moyen de paiement ; statut de synchro
/// tant que le reçu n'a pas de numéro.
class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale, required this.items});

  final Sale sale;

  /// Articles de la vente (vide si pas encore sur le téléphone).
  final List<SaleItemBrief> items;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Numéro 0 = pas encore attribué par le serveur : jamais affiché.
    final isSynced = sale.receiptNumber > 0;
    final time = DateFormat.Hm('fr_FR').format(sale.createdAt);
    return InkWell(
      onTap: () => context.push(Routes.saleDetail, extra: sale),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isSynced
                          ? 'Vente n° ${sale.receiptNumber} · $time'
                          : 'Vente · $time',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyStrong,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    formatFcfa(sale.totalAmount),
                    style: AppTypography.bodyStrong.copyWith(
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ],
              ),
              Text(
                items.isEmpty
                    ? sale.paymentMethod.label
                    : '${summarizeSaleItems(items)} · '
                          '${sale.paymentMethod.label}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.metaRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              if (!isSynced)
                const StatusIndicator(
                  label: 'En attente de synchro',
                  tone: StatusTone.warning,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Période sans vente : proposer la période plus large suivante (le
/// calendrier seulement en dernier recours, il double l'onglet « Dates »).
class _EmptyPeriod extends StatelessWidget {
  const _EmptyPeriod({required this.period, required this.onSelect});

  final _Period period;

  /// Null : pas d'autre période proposée (caissier).
  final ValueChanged<_Period>? onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final title = switch (period) {
      _Period.today => 'Aucune vente aujourd’hui',
      _Period.yesterday => 'Aucune vente hier',
      _Period.week => 'Aucune vente ces 7 derniers jours',
      _Period.month => 'Aucune vente ce mois-ci',
      _Period.custom => 'Aucune vente sur cette période',
    };
    final next = switch (period) {
      _Period.today || _Period.yesterday => _Period.week,
      _Period.week => _Period.month,
      _Period.month || _Period.custom => _Period.custom,
    };
    final message = period == _Period.today
        ? 'Vos ventes du jour apparaîtront ici.'
        : 'La boutique était peut-être fermée. Essayez une autre période.';
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.heading,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: colors.textSecondary),
          ),
          if (onSelect case final onSelect?) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: SecondaryButton(
                label: switch (next) {
                  _Period.week => 'Voir les 7 derniers jours',
                  _Period.month => 'Voir ce mois-ci',
                  _ => 'Choisir des dates',
                },
                onPressed: () => onSelect(next),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
