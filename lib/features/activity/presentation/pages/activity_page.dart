import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../members/providers/members_di_providers.dart';
import '../../../sales/presentation/pages/date_range_filter_sheet.dart';
import '../../../sales/presentation/providers/sales_period.dart';
import '../../../sales/providers/sales_di_providers.dart';
import '../../domain/entities/activity_item.dart';
import '../activity_labels.dart';
import '../providers/activity_providers.dart';
import '../widgets/activity_row.dart';
import '../widgets/member_choice_sheet.dart';

/// Filtres de nature. « À vérifier » ne filtre pas côté serveur
/// (`GET /activity` ne le permet pas) : toutes les natures sont demandées
/// et seules les lignes marquées sont gardées.
enum _KindFilter {
  all('Tout', {}),
  review('À vérifier', {}),
  sales('Ventes', {ActivityKind.sale}),
  returns('Retours', {ActivityKind.saleReturn}),
  cash('Caisse', {
    ActivityKind.cashMovement,
    ActivityKind.cashOpen,
    ActivityKind.cashClose,
  }),
  stock('Stock', {ActivityKind.stockAdjustment}),
  events('Événements', {ActivityKind.event});

  const _KindFilter(this.label, this.kinds);

  final String label;
  final Set<ActivityKind> kinds;
}

/// « Activité » (propriétaire, gérant ; `activity.view`, formule
/// Business) : ventes, retours, caisse, stock et événements de la boutique,
/// filtrés par nature, période et membre ; aujourd'hui à l'ouverture. Ouverte
/// depuis un employé
/// ([memberId]), le membre est fixé. En ligne uniquement.
class ActivityPage extends ConsumerStatefulWidget {
  /// Crée la page.
  const ActivityPage({this.memberId, super.key});

  /// Membre fixé (fiche d'un employé), null pour toute la boutique.
  final String? memberId;

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> {
  /// Jours inclus, en heure locale (fin comprise).
  late DateTimeRange _range;
  String? _memberId;
  var _kind = _KindFilter.all;

  @override
  void initState() {
    super.initState();
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    _range = DateTimeRange(start: today, end: today);
    _memberId = widget.memberId;
  }

  ActivityQuery get _query => ActivityQuery(
    from: _range.start,
    // Fin exclue : le lendemain du dernier jour.
    to: DateTime(_range.end.year, _range.end.month, _range.end.day + 1),
    memberId: _memberId,
    kinds: _kind.kinds,
  );

  Future<void> _pickPeriod() async {
    final picked = await showAppSheet<DateTimeRange>(
      context: context,
      builder: (_) => DateRangeFilterSheet(initialRange: _range),
    );
    if (picked != null && mounted) setState(() => _range = picked);
  }

  Future<void> _pickMember() async {
    final members = await ref.read(membersRepositoryProvider).localMembers();
    if (!mounted) return;
    final picked = await showMemberChoiceSheet(
      context,
      members: members,
      selectedId: _memberId,
    );
    if (picked != null && mounted) setState(() => _memberId = picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final fixed = widget.memberId;
    final memberId = _memberId;
    final memberName = memberId == null
        ? null
        : ref.watch(memberDisplayNameProvider(memberId)).value;
    final query = _query;
    final offline = ref.watch(isOnlineProvider).value == false;
    final feed = ref.watch(activityFeedProvider(query));
    final loaded = feed.value;
    final review = loaded == null
        ? null
        : reviewCount(loaded.items, more: loaded.nextCursor != null);
    return ShellPage(
      branch: ShellBranch.settings,
      title: fixed != null && memberName != null
          ? 'Activité de $memberName'
          : 'Activité',
      body: offline
          ? EmptyState(
              icon: AppIcons.cloudSlash,
              title: 'Activité disponible en ligne',
              message:
                  'Le journal est gardé sur le serveur. Reconnectez le '
                  'téléphone pour le consulter. Les ventes continuent d’être '
                  'enregistrées.',
              moreActions: [
                SecondaryButton(
                  label: 'Réessayer',
                  icon: AppIcons.arrowsClockwise,
                  height: 56,
                  onPressed: () => ref
                    ..invalidate(isOnlineProvider)
                    ..invalidate(activityFeedProvider(query)),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _filters(context, memberName: memberName, review: review),
                Expanded(
                  child: switch (feed) {
                    AsyncData(:final value) => _Feed(
                      query: query,
                      list: value,
                      reviewOnly: _kind == _KindFilter.review,
                    ),
                    AsyncError(:final error) => EmptyState(
                      icon: AppIcons.warning,
                      title: 'Chargement impossible',
                      message: errorToFrench(error),
                      actionLabel: 'Réessayer',
                      onAction: () =>
                          ref.invalidate(activityFeedProvider(query)),
                    ),
                    _ => const _LoadingFeed(),
                  },
                ),
              ],
            ),
    );
  }

  /// Nature, puis période et membre ; sur une seule rangée quand la fenêtre est
  /// basse, pour laisser la place au journal.
  Widget _filters(
    BuildContext context, {
    required String? memberName,
    required String? review,
  }) {
    final isShort = isShortWindow(context);
    final kinds = FilterKeys<_KindFilter>(
      filters: [
        for (final kind in _KindFilter.values)
          (
            value: kind,
            label: kind == _KindFilter.review && review != null
                ? '${kind.label} $review'
                : kind.label,
          ),
      ],
      selected: _kind,
      onSelected: (kind) => setState(() => _kind = kind),
    );
    final now = clock.now();
    final scope = [
      _ScopeKey(
        name: 'Période',
        label: periodLabel(_range),
        isActive:
            !DateUtils.isSameDay(_range.start, now) ||
            !DateUtils.isSameDay(_range.end, now),
        onTap: _pickPeriod,
      ),
      if (widget.memberId == null)
        _ScopeKey(
          name: 'Membre',
          label: memberName ?? 'Toute l’équipe',
          isActive: _memberId != null,
          onTap: _pickMember,
        ),
    ];
    if (isShort) {
      return Row(
        children: [
          const SizedBox(width: AppSpacing.md),
          for (final key in scope) ...[
            Flexible(child: key),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(flex: 2, child: kinds),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kinds,
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: scope,
          ),
        ),
      ],
    );
  }
}

/// Période ou membre choisi : ouvre une feuille ; cerclé quand il restreint le
/// journal.
class _ScopeKey extends StatelessWidget {
  const _ScopeKey({
    required this.name,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String name;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      label: name,
      child: QuickChoiceButton(
        label: label,
        isSelected: isActive,
        onTap: onTap,
      ),
    ),
  );
}

class _LoadingFeed extends StatelessWidget {
  const _LoadingFeed();

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(AppSpacing.md),
    itemCount: 5,
    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
    itemBuilder: (_, _) => const SkeletonBox(height: 54),
  );
}

/// Lignes chargées, regroupées par jour.
class _Feed extends ConsumerWidget {
  const _Feed({
    required this.query,
    required this.list,
    required this.reviewOnly,
  });

  final ActivityQuery query;
  final ActivityList list;
  final bool reviewOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = reviewOnly
        ? [
            for (final item in list.items)
              if (item.toReview) item,
          ]
        : list.items;
    final more = list.nextCursor != null;
    if (items.isEmpty && !more) {
      return reviewOnly
          ? const EmptyState(
              icon: AppIcons.check,
              title: 'Rien à vérifier',
              message: 'Aucune opération à vérifier sur cette période.',
            )
          : const EmptyState(
              icon: AppIcons.clock,
              title: 'Aucune activité',
              message: 'Rien sur cette période avec ces filtres.',
            );
    }
    final days = groupByDay(items, clock.now());
    return RefreshIndicator(
      onRefresh: () => ref.refresh(activityFeedProvider(query).future),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'Rien à vérifier sur les lignes chargées.',
                style: AppTypography.body,
              ),
            ),
          for (final day in days) ...[
            SectionHeader(day.label),
            for (final item in day.items) _FeedRow(item: item),
            const SizedBox(height: 14),
          ],
          if (more) _LoadMoreButton(query: query),
        ],
      ),
    );
  }
}

class _LoadMoreButton extends ConsumerStatefulWidget {
  const _LoadMoreButton({required this.query});

  final ActivityQuery query;

  @override
  ConsumerState<_LoadMoreButton> createState() => _LoadMoreButtonState();
}

class _LoadMoreButtonState extends ConsumerState<_LoadMoreButton> {
  bool _loading = false;

  Future<void> _loadMore() async {
    setState(() => _loading = true);
    try {
      await ref.read(activityFeedProvider(widget.query).notifier).loadMore();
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

class _FeedRow extends ConsumerWidget {
  const _FeedRow({required this.item});

  final ActivityItem item;

  bool get _opens => switch (item.kind) {
    ActivityKind.sale ||
    ActivityKind.cashOpen ||
    ActivityKind.cashClose => true,
    _ => false,
  };

  /// Détail consultable : la vente si elle est sur ce téléphone, la session
  /// de caisse pour une ouverture ou une clôture.
  Future<void> _open(BuildContext context, WidgetRef ref) async {
    switch (item.kind) {
      case ActivityKind.sale:
        final sale = await ref.read(salesRepositoryProvider).getSale(item.id);
        if (sale == null || !context.mounted) return;
        unawaited(context.push(Routes.saleDetail, extra: sale));
      case ActivityKind.cashOpen || ActivityKind.cashClose:
        unawaited(
          context.push(Routes.cashSessionDetail.replaceFirst(':id', item.id)),
        );
      case _:
        return;
    }
  }

  String? _name(WidgetRef ref, String? memberId) => memberId == null
      ? null
      : ref.watch(memberDisplayNameProvider(memberId)).value;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ActivityRow(
    item: item,
    people: activityPeople(
      item,
      author: _name(ref, item.memberId),
      target: _name(ref, item.targetMemberId),
    ),
    onTap: _opens ? () => _open(context, ref) : null,
  );
}
