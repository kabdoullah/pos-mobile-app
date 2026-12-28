import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../members/providers/members_di_providers.dart';
import '../../../sales/presentation/pages/date_range_filter_sheet.dart';
import '../../../sales/providers/sales_di_providers.dart';
import '../../domain/entities/activity_item.dart';
import '../activity_labels.dart';
import '../providers/activity_providers.dart';
import '../widgets/activity_timeline.dart';

/// Pastilles de nature. « À vérifier » ne filtre pas côté serveur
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
/// filtrés par membre, période et nature. Ouverte depuis un employé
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
    _range = DateTimeRange(
      start: today.subtract(const Duration(days: 6)),
      end: today,
    );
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
    final picked = await showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DateRangeFilterSheet(initialRange: _range),
    );
    if (picked != null && mounted) setState(() => _range = picked);
  }

  Future<void> _pickMember() async {
    final members = await ref.read(membersRepositoryProvider).localMembers();
    if (!mounted) return;
    final picked = await showModalBottomSheet<({String? id})>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ChoiceSheet<({String? id})>(
        title: 'Membre',
        choices: [
          (
            label: 'Toute l’équipe',
            value: (id: null),
            selected: _memberId == null,
          ),
          for (final member in members)
            (
              label: member.isActive
                  ? member.displayName
                  : '${member.displayName} (désactivé)',
              value: (id: member.id),
              selected: member.id == _memberId,
            ),
        ],
      ),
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
    return AppScaffold(
      title: fixed != null && memberName != null
          ? 'Activité de $memberName'
          : 'Activité',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hors ligne : filtres estompés et inactifs.
          IgnorePointer(
            ignoring: offline,
            child: Opacity(
              opacity: offline ? 0.45 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                          child: _FilterButton(
                            label: periodLabel(_range),
                            semanticsLabel: 'Période : ${periodLabel(_range)}',
                            onTap: _pickPeriod,
                          ),
                        ),
                        if (fixed == null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _FilterButton(
                              label: memberName ?? 'Toute l’équipe',
                              semanticsLabel:
                                  'Membre : ${memberName ?? 'toute l’équipe'}',
                              onTap: _pickMember,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!offline)
                    _KindChips(
                      selected: _kind,
                      reviewCount: review,
                      onSelected: (kind) => setState(() => _kind = kind),
                    ),
                ],
              ),
            ),
          ),
          if (offline) const SizedBox(height: 12),
          Divider(height: 1, color: AppColors.of(context).border),
          Expanded(
            child: offline
                ? _OfflineState(
                    onRetry: () => ref
                      ..invalidate(isOnlineProvider)
                      ..invalidate(activityFeedProvider(query)),
                  )
                : switch (feed) {
                    AsyncData(:final value) => _Feed(
                      query: query,
                      list: value,
                      reviewOnly: _kind == _KindFilter.review,
                    ),
                    AsyncError(:final error) => EmptyState(
                      icon: Icons.error_outline,
                      title: 'Chargement impossible',
                      message: errorToFrench(error),
                      actionLabel: 'Réessayer',
                      onAction: () =>
                          ref.invalidate(activityFeedProvider(query)),
                    ),
                    _ => const Center(child: AppLoadingIndicator()),
                  },
          ),
        ],
      ),
    );
  }
}

/// Rangée de pastilles de nature (onglets). « À vérifier » en ambre, avec
/// le nombre de lignes marquées parmi celles chargées.
class _KindChips extends StatelessWidget {
  const _KindChips({
    required this.selected,
    required this.reviewCount,
    required this.onSelected,
  });

  final _KindFilter selected;
  final String? reviewCount;
  final ValueChanged<_KindFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      child: Row(
        children: [
          for (final kind in _KindFilter.values) ...[
            if (kind != _KindFilter.values.first)
              const SizedBox(width: AppSpacing.sm),
            Builder(
              builder: (context) {
                final on = kind == selected;
                final warn = kind == _KindFilter.review;
                final count = reviewCount;
                final label = warn && count != null
                    ? '${kind.label} · $count'
                    : kind.label;
                final background = on
                    ? (warn ? colors.warning : colors.textPrimary)
                    : (warn ? colors.warningSubtle : colors.surface);
                final foreground = on
                    ? colors.surface
                    : (warn ? colors.warning : colors.textPrimary);
                final border = on
                    ? background
                    : (warn ? colors.warningSubtle : colors.border);
                final radius = BorderRadius.circular(18);
                return Semantics(
                  selected: on,
                  button: true,
                  child: Material(
                    color: background,
                    shape: RoundedRectangleBorder(
                      borderRadius: radius,
                      side: BorderSide(color: border),
                    ),
                    child: InkWell(
                      borderRadius: radius,
                      onTap: () => onSelected(kind),
                      child: Container(
                        height: 36,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          label,
                          style: AppTypography.meta.copyWith(color: foreground),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Frise des lignes chargées, regroupées par jour.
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
              icon: Icons.task_alt,
              title: 'Rien à vérifier',
              message: 'Aucune opération à vérifier sur cette période.',
            )
          : const EmptyState(
              icon: Icons.history,
              title: 'Aucune activité',
              message: 'Rien sur cette période avec ces filtres.',
            );
    }
    final days = groupByDay(items, clock.now());
    return RefreshIndicator(
      onRefresh: () => ref.refresh(activityFeedProvider(query).future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                'Rien à vérifier sur les lignes chargées.',
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: AppColors.of(context).textSecondary,
                ),
              ),
            ),
          for (final day in days) ...[
            ActivityDayHeader(day: day),
            for (final item in day.items) _ActivityRow(item: item),
          ],
          if (more) ...[
            const SizedBox(height: AppSpacing.md),
            _LoadMoreButton(query: query),
          ],
        ],
      ),
    );
  }
}

/// Hors ligne : le journal est sur le serveur.
class _OfflineState extends StatelessWidget {
  const _OfflineState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, AppSpacing.lg, 32, 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.surfaceSunken,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_outlined,
                size: 30,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: Text(
                'Activité disponible en ligne',
                textAlign: TextAlign.center,
                style: AppTypography.heading.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Le journal est gardé sur le serveur. Reconnectez le téléphone '
              'pour le consulter. Les ventes continuent d’être enregistrées.',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: 20),
            SecondaryButton(label: 'Réessayer', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

/// Filtre de la barre : libellé de la valeur choisie, ouvre une feuille.
class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpacing.radiusControl);
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(Icons.expand_more, color: colors.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Feuille à choix unique.
class _ChoiceSheet<T> extends StatelessWidget {
  const _ChoiceSheet({required this.title, required this.choices});

  final String title;
  final List<({String label, T value, bool selected})> choices;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Semantics(
                header: true,
                child: Text(title, style: AppTypography.sectionTitle),
              ),
            ),
            for (final choice in choices)
              ListTile(
                title: Text(choice.label),
                selected: choice.selected,
                trailing: choice.selected
                    ? Icon(Icons.check, color: colors.selectedBorder)
                    : null,
                onTap: () => Navigator.of(context).pop(choice.value),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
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
  Widget build(BuildContext context) => _loading
      ? const Center(child: AppLoadingIndicator.small())
      : SecondaryButton(label: 'Voir plus', onPressed: _loadMore);
}

class _ActivityRow extends ConsumerWidget {
  const _ActivityRow({required this.item});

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
  Widget build(BuildContext context, WidgetRef ref) => ActivityTimelineRow(
    item: item,
    people: activityPeople(
      item,
      author: _name(ref, item.memberId),
      target: _name(ref, item.targetMemberId),
    ),
    onTap: _opens ? () => _open(context, ref) : null,
  );
}
