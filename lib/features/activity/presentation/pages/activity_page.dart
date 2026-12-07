import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../members/providers/members_di_providers.dart';
import '../../../sales/presentation/pages/date_range_filter_sheet.dart';
import '../../../sales/providers/sales_di_providers.dart';
import '../../domain/entities/activity_item.dart';
import '../activity_labels.dart';
import '../providers/activity_providers.dart';

/// Regroupement des natures proposé dans le filtre.
enum _KindFilter {
  all('Toutes natures', {}),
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
            label: 'Tous les membres',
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

  Future<void> _pickKind() async {
    final picked = await showModalBottomSheet<_KindFilter>(
      context: context,
      builder: (context) => _ChoiceSheet<_KindFilter>(
        title: 'Nature',
        choices: [
          for (final kind in _KindFilter.values)
            (label: kind.label, value: kind, selected: kind == _kind),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _kind = picked);
  }

  @override
  Widget build(BuildContext context) {
    final fixed = widget.memberId;
    final memberId = _memberId;
    final memberName = memberId == null
        ? null
        : ref.watch(memberDisplayNameProvider(memberId)).value;
    final query = _query;
    final feed = ref.watch(activityFeedProvider(query));
    return AppScaffold(
      title: fixed != null && memberName != null
          ? 'Activité de $memberName'
          : 'Activité',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                _FilterButton(
                  label: periodLabel(_range),
                  semanticsLabel: 'Période : ${periodLabel(_range)}',
                  onTap: _pickPeriod,
                ),
                if (fixed == null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _FilterButton(
                    label: memberName ?? 'Tous les membres',
                    semanticsLabel:
                        'Membre : ${memberName ?? 'tous les membres'}',
                    onTap: _pickMember,
                  ),
                ],
                const SizedBox(width: AppSpacing.sm),
                _FilterButton(
                  label: _kind.label,
                  semanticsLabel: 'Nature : ${_kind.label}',
                  onTap: _pickKind,
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (feed) {
              AsyncData(:final value) when value.items.isEmpty =>
                const EmptyState(
                  icon: Icons.history,
                  title: 'Aucune activité',
                  message: 'Rien sur cette période avec ces filtres.',
                ),
              AsyncData(:final value) => RefreshIndicator(
                onRefresh: () =>
                    ref.refresh(activityFeedProvider(query).future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  children: [
                    FlatList(
                      children: [
                        for (final item in value.items)
                          _ActivityRow(item: item),
                      ],
                    ),
                    if (value.nextCursor != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      _LoadMoreButton(query: query),
                    ],
                  ],
                ),
              ),
              AsyncError(:final error) => EmptyState(
                icon: Icons.error_outline,
                title: 'Chargement impossible',
                message: errorToFrench(error),
                actionLabel: 'Réessayer',
                onAction: () => ref.invalidate(activityFeedProvider(query)),
              ),
              _ => const Center(child: AppLoadingIndicator()),
            },
          ),
        ],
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
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: AppTypography.meta),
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
                    ? Icon(Icons.check, color: colors.action)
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

  static final _time = DateFormat('d MMM, HH:mm', 'fr_FR');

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
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final secondary = AppTypography.meta.copyWith(color: colors.textSecondary);
    final detail = activityDetail(item);
    final amount = item.amount;
    final people = activityPeople(
      item,
      author: _name(ref, item.memberId),
      target: _name(ref, item.targetMemberId),
    );
    return MergeSemantics(
      child: InkWell(
        onTap: _opens ? () => _open(context, ref) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(activityTitle(item), style: AppTypography.body),
                    const SizedBox(height: AppSpacing.xs),
                    Text(people, style: secondary),
                    if (detail != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(detail, style: secondary),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Text(_time.format(item.at.toLocal()), style: secondary),
                    if (item.toReview) ...[
                      const SizedBox(height: AppSpacing.xs),
                      const StatusIndicator(
                        label: 'À vérifier',
                        tone: StatusTone.warning,
                      ),
                    ],
                  ],
                ),
              ),
              if (amount != null)
                AmountDisplay(amount: amount, size: AmountSize.small),
            ],
          ),
        ),
      ),
    );
  }
}
