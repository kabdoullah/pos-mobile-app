import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../../core/widgets/split_view.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../domain/entities/store_member.dart';
import '../member_flows.dart';
import '../member_labels.dart';
import '../providers/members_providers.dart';
import '../widgets/member_detail_view.dart';
import '../widgets/member_row.dart';
import '../widgets/team_shortcuts.dart';

/// Nombre de membres à partir duquel la recherche apparaît : en dessous, la
/// liste se lit d'un coup d'œil.
const teamSearchThreshold = 6;

/// « Équipe » (propriétaire, `members.manage`) : l'activité, les appareils,
/// puis les membres avec leurs ventes du jour sur ce téléphone. Sur tablette et
/// téléphone en paysage, la fiche du membre choisi s'affiche à droite.
class TeamPage extends ConsumerStatefulWidget {
  /// Crée l'écran.
  const TeamPage({super.key});

  @override
  ConsumerState<TeamPage> createState() => _TeamPageState();
}

class _TeamPageState extends ConsumerState<TeamPage> {
  final _search = TextEditingController();
  MemberFilter _filter = MemberFilter.all;

  /// Membre choisi ; `null` = le premier de la liste.
  String? _selectedId;

  /// Une écriture est en cours dans la fiche affichée à côté : changer de
  /// membre la fermerait, et un code d'activation serait perdu.
  bool _isWriting = false;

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

  void _add() => unawaited(addMember(context, ref));

  void _open(StoreMember member, {required bool isSplit}) {
    if (isSplit) {
      if (!_isWriting) setState(() => _selectedId = member.id);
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

  @override
  Widget build(BuildContext context) => ShellFrame(
    branch: ShellBranch.settings,
    confirmLeave: () async => !_isWriting,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isSplit = width >= ResponsiveBreakpoints.medium;
        final isShort = isShortWindow(context);
        final margin = isSplit && !isShort ? AppSpacing.s20 : AppSpacing.md;
        // Téléphone en paysage : la barre du bas prendrait la place de la
        // liste, le bouton monte dans l'en-tête.
        final actions = [
          if (isShort)
            IconButton(
              tooltip: 'Ajouter un employé',
              onPressed: _add,
              icon: const Icon(AppIcons.plus),
            ),
        ];
        return Scaffold(
          appBar: isSplit
              ? null
              : PageAppBar(title: 'Équipe', actions: actions),
          body: SafeArea(
            bottom: false,
            child: SplitView(
              listWidth: math.min(430, width * 0.45),
              list: (context, {required isSplit}) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isSplit)
                    PanelHeader(
                      title: 'Équipe',
                      isCompact: isShort,
                      titleStyle: isShort ? null : AppTypography.tabTitleWide,
                      leading: isShort ? const PanelBackKey() : null,
                      actions: actions,
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _refresh,
                      child: _list(context, isSplit: isSplit, margin: margin),
                    ),
                  ),
                  if (!isShort)
                    BottomActionBar(
                      margin: margin,
                      child: PrimaryButton(
                        label: 'Ajouter un employé',
                        icon: AppIcons.plus,
                        height: AppSpacing.buttonHeight,
                        isProminent: true,
                        onPressed: _add,
                      ),
                    ),
                ],
              ),
              detail: (context) => _detail(context, isShort: isShort),
            ),
          ),
        );
      },
    ),
  );

  Widget _list(
    BuildContext context, {
    required bool isSplit,
    required double margin,
  }) {
    final members = ref.watch(storeMembersProvider);
    final showAmount = ref
        .watch(permissionsProvider)
        .can(AppPermission.salesViewAll);
    final inset = EdgeInsets.symmetric(horizontal: margin);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [
        Padding(padding: inset, child: const ReviewBanner()),
        Padding(padding: inset, child: const TeamShortcuts()),
        const SizedBox(height: 14),
        Padding(padding: inset, child: const SectionHeader('Employés')),
        ...members.when(
          // Une relecture garde la liste affichée.
          skipLoadingOnRefresh: true,
          loading: () => [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: inset.copyWith(top: AppSpacing.sm),
                child: const SkeletonBox(height: 60),
              ),
          ],
          error: (e, _) => [
            EmptyState(
              icon: AppIcons.cloudSlash,
              title: 'Impossible de charger les employés',
              message: errorToFrench(e),
              actionLabel: 'Réessayer',
              onAction: () => ref.invalidate(storeMembersProvider),
            ),
          ],
          data: (members) => _members(
            context,
            members,
            isSplit: isSplit,
            showAmount: showAmount,
            margin: margin,
          ),
        ),
      ],
    );
  }

  List<Widget> _members(
    BuildContext context,
    List<StoreMember> members, {
    required bool isSplit,
    required bool showAmount,
    required double margin,
  }) {
    final colors = AppColors.of(context);
    final inset = EdgeInsets.symmetric(horizontal: margin);
    final filter = _activeFilter(members);
    final visible = _visible(members);
    final selectedId = isSplit ? _shown(members)?.id : null;
    return [
      if (members.length >= teamSearchThreshold)
        Padding(
          padding: inset.copyWith(bottom: AppSpacing.xs),
          child: AppSearchBar(
            controller: _search,
            hintText: 'Rechercher un employé',
            onChanged: (_) => setState(() {}),
          ),
        ),
      // Le propriétaire seul : rien à filtrer.
      if (members.length > 1)
        FilterKeys<MemberFilter>(
          margin: margin,
          filters: [
            for (final f in MemberFilter.values)
              if (members.where(f.accepts).length case final count
                  when count > 0)
                (value: f, label: '${f.label} $count'),
          ],
          selected: filter,
          onSelected: (f) => setState(() => _filter = f),
        ),
      if (visible.isEmpty)
        Padding(
          padding: inset.copyWith(top: AppSpacing.md, bottom: AppSpacing.md),
          child: Text(
            'Aucun employé ne correspond.',
            style: AppTypography.body.copyWith(color: colors.textSecondary),
          ),
        ),
      for (final member in visible)
        MemberRow(
          key: ValueKey(member.id),
          member: member,
          showAmount: showAmount,
          margin: margin,
          isSelected: member.id == selectedId,
          onTap: () => _open(member, isSplit: isSplit),
        ),
      if (showAmount)
        Padding(
          padding: inset.copyWith(top: 14),
          child: Text(
            salesSourceNote(context),
            style: AppTypography.metaRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
    ];
  }

  /// Filtre choisi, ou tous si plus personne n'y entre (dernier employé en
  /// attente activé).
  MemberFilter _activeFilter(List<StoreMember> members) =>
      members.any(_filter.accepts) ? _filter : MemberFilter.all;

  /// Membres retenus par le filtre et la recherche (nom, sans tenir compte de
  /// la casse).
  List<StoreMember> _visible(List<StoreMember> members) {
    final filter = _activeFilter(members);
    final query = members.length < teamSearchThreshold
        ? ''
        : _search.text.trim().toLowerCase();
    return [
      for (final m in members)
        if (filter.accepts(m) && m.displayName.toLowerCase().contains(query)) m,
    ];
  }

  /// Membre montré à droite : celui qu'on a choisi, sinon le premier de la
  /// liste.
  StoreMember? _shown(List<StoreMember> members) =>
      members.where((m) => m.id == _selectedId).firstOrNull ??
      _visible(members).firstOrNull ??
      members.firstOrNull;

  Widget _detail(BuildContext context, {required bool isShort}) {
    final member = _shown(ref.watch(storeMembersProvider).value ?? const []);
    if (member == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: member.displayName, isCompact: isShort),
        Expanded(
          child: MemberDetailView(
            // Un autre membre se lit depuis le début.
            key: ValueKey(member.id),
            member: member,
            margin: isShort ? AppSpacing.md : AppSpacing.s20,
            onWriting: (isWriting) => _isWriting = isWriting,
          ),
        ),
      ],
    );
  }
}

/// D'où viennent les montants : le serveur seul connaît les ventes des autres
/// appareils.
String salesSourceNote(BuildContext context) {
  final isTablet =
      MediaQuery.sizeOf(context).shortestSide >= ResponsiveBreakpoints.medium;
  return 'Montants : ventes du jour enregistrées sur '
      '${isTablet ? 'cette tablette' : 'ce téléphone'}.';
}
