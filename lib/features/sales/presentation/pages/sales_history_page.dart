import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../../core/widgets/tab_back_scope.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../home/presentation/providers/home_providers.dart';
import '../../../returns/presentation/widgets/sale_return_view.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sale_item_brief.dart';
import '../providers/sales_period.dart';
import '../providers/sales_providers.dart';
import '../widgets/empty_sales_period.dart';
import '../widgets/sale_detail_view.dart';
import '../widgets/sale_step_layout.dart';
import '../widgets/sales_history_list.dart';
import 'date_range_filter_sheet.dart';

/// Onglet Historique : période (Aujourd'hui, Hier, 7 jours, Ce mois-ci,
/// Dates), recherche par produit, montant ou n° de reçu, ventes groupées par
/// jour avec le total du jour.
///
/// Sur tablette et sur un téléphone en paysage, le détail de la vente choisie
/// s'affiche à droite ; sur tablette, le retour d'articles aussi.
class SalesHistoryPage extends ConsumerStatefulWidget {
  /// Crée l'onglet Historique.
  const SalesHistoryPage({super.key});

  @override
  ConsumerState<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends ConsumerState<SalesHistoryPage> {
  SalesPeriod _period = SalesPeriod.today;

  /// Dates choisies, pour [SalesPeriod.custom] seulement : les autres périodes
  /// suivent le jour courant (l'onglet peut rester ouvert après minuit).
  DateTimeRange? _customRange;
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  bool _wasActive = false;

  /// Téléphone en paysage : la recherche a pris la place du titre.
  bool _isSearching = false;

  /// Vente choisie dans la liste ; `null` = la première de la liste.
  String? _selectedId;

  /// Vente dont le retour est en cours à droite. Gardée telle qu'à
  /// l'ouverture : la saisie lui est attachée.
  Sale? _returning;
  final _returnKey = GlobalKey<SaleReturnViewState>();

  // Place mesurée à la dernière construction.
  bool _hasPanel = false;
  bool _hasRoomForReturn = false;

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
      _isSearching = false;
    }
    _wasActive = isActive;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Dates affichées quand le jour courant est [today].
  DateTimeRange _rangeAt(DateTime today) => switch ((_period, _customRange)) {
    (SalesPeriod.custom, final custom?) => custom,
    _ => _period.rangeAt(today),
  };

  Future<void> _selectPeriod(SalesPeriod period) async {
    if (period != SalesPeriod.custom) {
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
      // Une plage qui correspond à un filtre l'active.
      _period = SalesPeriod.of(picked, today);
    });
  }

  Future<void> _openSale(Sale sale) async {
    if (!_hasPanel) {
      unawaited(context.push(Routes.saleDetail, extra: sale));
      return;
    }
    if (_returning != null) {
      if (_returning!.id == sale.id) return;
      if (!(await _returnKey.currentState?.confirmLeave() ?? true)) return;
    }
    if (!mounted) return;
    setState(() {
      _returning = null;
      _selectedId = sale.id;
    });
  }

  void _startReturn(Sale sale) => setState(() {
    _returning = sale;
    _selectedId = sale.id;
  });

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _query = '';
      }
    });
    if (_isSearching) _searchFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(permissionsProvider);
    // Recalculée au changement de jour.
    final today = ref.watch(todayProvider);
    final range = _rangeAt(today);
    // Formule gratuite : 30 derniers jours seulement (ADR-0017). Les ventes
    // plus anciennes restent sur l'appareil, elles ne sont pas affichées.
    final floor = ref.watch(entitlementsProvider).historyStart(clock.now());
    final isLimited = floor != null && range.start.isBefore(floor);
    final start = isLimited ? floor : range.start;
    final provider = salesHistoryProvider(startDate: start, endDate: range.end);
    final sales = ref.watch(provider);
    // Articles par vente : résumé de chaque ligne et recherche par produit.
    // Absents (chargement, erreur) : la liste s'affiche quand même.
    final items =
        ref
            .watch(
              salesHistoryItemsProvider(startDate: start, endDate: range.end),
            )
            .value ??
        const <String, List<SaleItemBrief>>{};
    // Caissier (TD-6) : ses ventes du jour seulement, sans choix de période
    // (les providers ramènent la plage à aujourd'hui).
    final isOwnOnly = ref.watch(salesScopeProvider) != null;
    // Changement d'utilisateur : le retour commencé ne le suit pas.
    final returning = permissions.can(AppPermission.returnsCreate)
        ? _returning
        : null;
    final branch = ActiveShellBranch.maybeOf(context);

    return TabBackScope(
      isActive:
          returning != null &&
          (branch == null || branch == ShellBranch.salesHistory),
      onBack: () => _returnKey.currentState?.back(),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final isWide = width >= ResponsiveBreakpoints.medium;
              final isCompact =
                  isWide &&
                  MediaQuery.sizeOf(context).height < AppRail.compactHeight;
              final hasSales = sales.value?.isNotEmpty ?? false;
              _hasPanel = isWide && (hasSales || returning != null);
              _hasRoomForReturn = _hasPanel && !isCompact;
              final margin = isWide && !isCompact
                  ? AppSpacing.s20
                  : AppSpacing.md;
              final returnView = returning == null
                  ? null
                  : SaleReturnView(
                      key: _returnKey,
                      sale: returning,
                      layout: SaleStepLayout.panel,
                      onClose: () => setState(() => _returning = null),
                    );
              // Fenêtre rétrécie pendant la saisie : le retour occupe l'écran,
              // la liste garde sa place dessous.
              final isReturnAlone = returnView != null && !_hasRoomForReturn;
              final visible = searchSales(
                sales.value ?? const [],
                _query,
                items: items,
              );
              final shown = _hasPanel && returning == null
                  ? _shownSale(sales.requireValue, visible)
                  : returning;

              return Stack(
                fit: StackFit.expand,
                children: [
                  Visibility(
                    visible: !isReturnAlone,
                    maintainState: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Toujours le premier enfant : la recherche et le
                        // défilement survivent à une rotation.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Header(
                                title: isOwnOnly
                                    ? 'Mes ventes du jour'
                                    : 'Historique',
                                isCompact: isCompact,
                                margin: margin,
                                search: sales.hasError
                                    ? null
                                    : AppSearchBar(
                                        controller: _searchController,
                                        focusNode: _searchFocus,
                                        height: isCompact
                                            ? 48
                                            : AppSpacing.searchHeight,
                                        onChanged: (value) =>
                                            setState(() => _query = value),
                                        hintText:
                                            'Produit, montant ou n° de reçu',
                                      ),
                                isSearching: _isSearching || _query.isNotEmpty,
                                onToggleSearch: _toggleSearch,
                              ),
                              if (!isOwnOnly && !sales.hasError)
                                _filters(range, margin),
                              Expanded(
                                child: sales.when(
                                  loading: () => _LoadingList(margin: margin),
                                  error: (_, _) => _LoadingError(
                                    onRetry: () => ref.invalidate(provider),
                                  ),
                                  data: (all) => all.isEmpty
                                      ? _emptyPeriod(
                                          margin: margin,
                                          isLimited: isLimited,
                                          isOwnOnly: isOwnOnly,
                                          canSell: permissions.can(
                                            AppPermission.salesCreate,
                                          ),
                                        )
                                      : SalesHistoryList(
                                          sales: visible,
                                          items: items,
                                          query: _query,
                                          isLimited: isLimited,
                                          selectedId: _hasPanel
                                              ? shown?.id
                                              : null,
                                          isCompact: isCompact,
                                          margin: margin,
                                          onOpen: _openSale,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_hasPanel) ...[
                          VerticalDivider(
                            width: 1,
                            color: AppColors.of(context).border,
                          ),
                          SizedBox(
                            width: _panelWidth(
                              width,
                              isCompact: isCompact,
                              isReturn: returnView != null,
                            ),
                            child: isReturnAlone
                                ? null
                                : returnView ??
                                      SaleDetailView(
                                        // Une autre vente se lit depuis le
                                        // début.
                                        key: ValueKey(shown!.id),
                                        sale: shown,
                                        layout: isCompact
                                            ? SaleStepLayout.compact
                                            : SaleStepLayout.panel,
                                        onReturn: _hasRoomForReturn
                                            ? () => _startReturn(shown)
                                            : null,
                                      ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isReturnAlone) returnView,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static double _panelWidth(
    double width, {
    required bool isCompact,
    required bool isReturn,
  }) => math.min(
    // La liste garde au moins 44 % de la place.
    width * 0.56,
    isCompact
        ? 370
        : width < 900
        ? 384
        : isReturn
        ? 470
        : 460,
  );

  /// Vente montrée à droite : celle qu'on a choisie, sinon la première de la
  /// liste.
  Sale _shownSale(List<Sale> sales, List<Sale> visible) =>
      sales.where((s) => s.id == _selectedId).firstOrNull ??
      visible.firstOrNull ??
      sales.first;

  Widget _filters(DateTimeRange range, double margin) =>
      FilterKeys<SalesPeriod>(
        margin: margin,
        filters: [
          (value: SalesPeriod.today, label: 'Aujourd’hui'),
          (value: SalesPeriod.yesterday, label: 'Hier'),
          (value: SalesPeriod.week, label: '7 jours'),
          (value: SalesPeriod.month, label: 'Ce mois-ci'),
          (
            value: SalesPeriod.custom,
            label: _period == SalesPeriod.custom ? periodLabel(range) : 'Dates',
          ),
        ],
        selected: _period,
        onSelected: _selectPeriod,
      );

  Widget _emptyPeriod({
    required double margin,
    required bool isLimited,
    required bool isOwnOnly,
    required bool canSell,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: margin),
        child: Column(
          children: [
            if (isLimited) const LimitedHistoryNotice(),
            const OfflineSalesNotice(pendingCount: 0),
          ],
        ),
      ),
      Expanded(
        child: EmptySalesPeriod(
          period: isOwnOnly ? SalesPeriod.today : _period,
          canSell: canSell,
          onSelect: isOwnOnly ? null : _selectPeriod,
        ),
      ),
    ],
  );
}

/// Titre de l'onglet et recherche : l'un sous l'autre, ou, sur un téléphone en
/// paysage, l'un à la place de l'autre.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.isCompact,
    required this.margin,
    required this.search,
    required this.isSearching,
    required this.onToggleSearch,
  });

  final String title;
  final bool isCompact;
  final double margin;

  /// `null` = rien à chercher.
  final Widget? search;
  final bool isSearching;
  final VoidCallback onToggleSearch;

  @override
  Widget build(BuildContext context) {
    final search = this.search;
    final isWide = margin > AppSpacing.md;
    final titleText = Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: TabTitle(
          title,
          style: isCompact
              ? AppTypography.weight(AppTypography.screenTitle, 850)
              : null,
        ),
      ),
    );
    if (isCompact) {
      return Padding(
        padding: EdgeInsets.fromLTRB(margin, 10, 10, 0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Row(
            spacing: AppSpacing.xs,
            children: [
              Expanded(
                child: isSearching && search != null ? search : titleText,
              ),
              if (search != null)
                IconButton(
                  tooltip: isSearching
                      ? 'Fermer la recherche'
                      : 'Rechercher une vente',
                  onPressed: onToggleSearch,
                  icon: Icon(
                    isSearching ? AppIcons.x : AppIcons.magnifyingGlass,
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        margin,
        isWide ? AppSpacing.s20 : AppSpacing.sm,
        margin,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: isWide ? 64 : 52, child: titleText),
          ?search,
        ],
      ),
    );
  }
}

class _LoadingError extends StatelessWidget {
  const _LoadingError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
    child: EmptyState(
      icon: AppIcons.warning,
      title: 'Impossible de charger les ventes',
      message: 'Vos ventes ne sont pas effacées. Réessayez dans un instant.',
      actionLabel: 'Réessayer',
      actionIcon: AppIcons.arrowsClockwise,
      onAction: onRetry,
    ),
  );
}

class _LoadingList extends StatelessWidget {
  const _LoadingList({required this.margin});

  final double margin;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.symmetric(horizontal: margin, vertical: AppSpacing.sm),
    physics: const NeverScrollableScrollPhysics(),
    children: [
      for (var i = 0; i < 5; i++) ...[
        const SkeletonBox(height: 56),
        const SizedBox(height: AppSpacing.sm),
      ],
    ],
  );
}
