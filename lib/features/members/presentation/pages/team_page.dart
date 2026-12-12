import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../domain/entities/store_member.dart';
import '../member_flows.dart';
import '../member_labels.dart';
import '../providers/members_providers.dart';
import '../widgets/member_detail_view.dart';
import '../widgets/member_filters.dart';
import '../widgets/member_row.dart';
import '../widgets/team_shortcuts.dart';

/// Nombre de membres à partir duquel la recherche et les filtres
/// apparaissent : en dessous, la liste se lit d'un coup d'œil.
const teamSearchThreshold = 6;

/// Largeur à partir de laquelle la fiche s'affiche à côté de la liste.
const _wideLayoutWidth = 600.0;

/// « Équipe » (propriétaire, `members.manage`) : opérations à vérifier,
/// raccourcis vers l'activité et les appareils, puis les membres avec leurs
/// ventes du jour sur ce téléphone. Sur tablette, la fiche du membre choisi
/// s'affiche à droite.
class TeamPage extends ConsumerStatefulWidget {
  /// Crée l'écran.
  const TeamPage({super.key});

  @override
  ConsumerState<TeamPage> createState() => _TeamPageState();
}

class _TeamPageState extends ConsumerState<TeamPage> {
  final _search = TextEditingController();
  var _filter = MemberFilter.all;
  String? _selectedId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    ref
      ..invalidate(operationsToReviewProvider)
      ..invalidate(devicesProvider);
    return ref.refresh(storeMembersProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const BackButton(), title: const Text('Équipe')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _wideLayoutWidth;
          // Le bouton d'ajout reste fixé sous la liste : sur tablette, sous
          // la colonne de la liste seulement, pas sous la fiche.
          final list = Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: _buildList(context, wide: wide),
                ),
              ),
              const _AddMemberFooter(),
            ],
          );
          if (!wide) return list;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 400, child: list),
              VerticalDivider(width: 1, color: AppColors.of(context).border),
              Expanded(child: _buildSidePanel(context)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildList(BuildContext context, {required bool wide}) {
    final colors = AppColors.of(context);
    final members = ref.watch(storeMembersProvider);
    final showAmount = ref
        .watch(permissionsProvider)
        .can(AppPermission.salesViewAll);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        const ReviewBanner(),
        const TeamShortcuts(),
        const OverlineHeader('Employés'),
        ...members.when(
          loading: () => [
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: AppLoadingIndicator()),
            ),
          ],
          error: (e, _) => [
            EmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Impossible de charger les employés',
              message: errorToFrench(e),
              actionLabel: 'Réessayer',
              onAction: () => ref.invalidate(storeMembersProvider),
            ),
          ],
          data: (members) => [
            if (showAmount)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Text(
                  'Montants : ventes du jour enregistrées sur ce téléphone.',
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            if (members.length >= teamSearchThreshold) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: AppSearchBar(
                  controller: _search,
                  hintText: 'Rechercher un employé',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              MemberFilterBar(
                selected: _filter,
                counts: {
                  for (final f in MemberFilter.values)
                    f: members.where(f.accepts).length,
                },
                onChanged: (f) => setState(() => _filter = f),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            _MemberListBody(
              members: _visible(members),
              showAmount: showAmount,
              selectedId: wide ? _selectedId : null,
              onOpen: (member) => _open(member, wide: wide),
              filterKey: '${_filter.name}|${_search.text}',
            ),
          ],
        ),
      ],
    );
  }

  /// Membres retenus par le filtre et la recherche (nom, sans tenir compte
  /// de la casse). Sous le seuil, tous.
  List<StoreMember> _visible(List<StoreMember> members) {
    if (members.length < teamSearchThreshold) return members;
    final query = _search.text.trim().toLowerCase();
    return [
      for (final m in members)
        if (_filter.accepts(m) &&
            (query.isEmpty || m.displayName.toLowerCase().contains(query)))
          m,
    ];
  }

  void _open(StoreMember member, {required bool wide}) {
    if (wide) {
      setState(() => _selectedId = member.id);
      return;
    }
    unawaited(
      context.push(
        Uri(
          path: Routes.teamMember,
          queryParameters: {'id': member.id},
        ).toString(),
      ),
    );
  }

  Widget _buildSidePanel(BuildContext context) {
    final colors = AppColors.of(context);
    final members = ref.watch(storeMembersProvider).value ?? const [];
    final member = members.where((m) => m.id == _selectedId).firstOrNull;
    if (member == null) {
      return Center(
        child: Text(
          'Choisissez un employé',
          style: AppTypography.body.copyWith(color: colors.textSecondary),
        ),
      );
    }
    return MemberDetailView(key: ValueKey(member.id), member: member);
  }
}

/// Pied fixé en bas de la liste : « Ajouter un employé », toujours visible,
/// séparé de la liste par un filet.
class _AddMemberFooter extends ConsumerWidget {
  const _AddMemberFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            12,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: PrimaryButton(
            label: 'Ajouter un employé',
            icon: Icons.person_add_alt_1_outlined,
            onPressed: () => addMember(context, ref),
          ),
        ),
      ),
    );
  }
}

/// Lignes des membres ; un changement de filtre ou de recherche recompose
/// la liste par un fondu de 150 ms.
class _MemberListBody extends StatelessWidget {
  const _MemberListBody({
    required this.members,
    required this.showAmount,
    required this.selectedId,
    required this.onOpen,
    required this.filterKey,
  });

  final List<StoreMember> members;
  final bool showAmount;
  final String? selectedId;
  final ValueChanged<StoreMember> onOpen;
  final String filterKey;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget child = members.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Aucun employé ne correspond.',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppColors.of(context).textSecondary,
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: AppListGroup(
              dividerIndent: 0,
              children: [
                for (final m in members)
                  MemberRow(
                    member: m,
                    showAmount: showAmount,
                    selected: m.id == selectedId,
                    onTap: () => onOpen(m),
                  ),
              ],
            ),
          );
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 150),
      child: KeyedSubtree(key: ValueKey(filterKey), child: child),
    );
  }
}
