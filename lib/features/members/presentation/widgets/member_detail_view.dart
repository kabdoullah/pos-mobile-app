import 'dart:async';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../../domain/entities/store_member.dart';
import '../member_flows.dart';
import '../member_labels.dart';
import '../providers/members_providers.dart';

/// Écriture en cours sur une fiche.
enum _Write { reset, reactivate, deactivate }

/// Fiche d'un membre : ventes du jour, informations, gestion et zone sensible.
/// Partagée par la page (téléphone) et le panneau de droite de « Équipe »
/// (tablette), qui portent le nom.
///
/// Celle du propriétaire est à lire : il se modifie depuis son compte
/// (`OWNER_NOT_EDITABLE`).
class MemberDetailView extends ConsumerStatefulWidget {
  /// Crée la fiche de [member].
  const MemberDetailView({
    required this.member,
    this.margin = AppSpacing.md,
    this.showsSource = false,
    this.onWriting,
    super.key,
  });

  /// Le membre affiché (lu dans `storeMembersProvider` par l'appelant).
  final StoreMember member;

  /// Marge à gauche et à droite.
  final double margin;

  /// Dit d'où viennent les montants ; inutile à côté de la liste, qui le dit.
  final bool showsSource;

  /// Début et fin d'une écriture : la fiche doit rester affichée entre les
  /// deux.
  final ValueChanged<bool>? onWriting;

  @override
  ConsumerState<MemberDetailView> createState() => _MemberDetailViewState();
}

class _MemberDetailViewState extends ConsumerState<MemberDetailView> {
  /// Un parcours est ouvert : un second appui ne le relance pas.
  bool _isBusy = false;

  _Write? _writing;

  StoreMember get _member => widget.member;

  Future<void> _start(Future<void> Function() flow) async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      await flow();
    } finally {
      _isBusy = false;
    }
  }

  ValueChanged<bool> _marks(_Write write) => (isWriting) {
    widget.onWriting?.call(isWriting);
    if (mounted) setState(() => _writing = isWriting ? write : null);
  };

  Future<void> _openActivity() async {
    if (!await ensureOnline(context, ref, action: 'L’activité') || !mounted) {
      return;
    }
    if (await requireFeature(context, ref, PlanFeature.employeeActivity) &&
        mounted) {
      unawaited(
        context.push(
          Uri(
            path: Routes.activity,
            queryParameters: {'member': _member.id},
          ).toString(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final permissions = ref.watch(permissionsProvider);
    final canViewActivity = permissions.can(AppPermission.activityView);
    final isPinSet = _member.pinSet || _member.isOwner;
    final note = AppTypography.metaRegular.copyWith(
      color: colors.textSecondary,
    );
    const gap = SizedBox(height: AppSpacing.md);
    // Quitter pendant l'écriture perdrait le code d'activation, montré une
    // seule fois.
    return PopScope(
      canPop: _writing == null,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          widget.margin,
          0,
          widget.margin,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (permissions.can(AppPermission.salesViewAll)) ...[
            _TodayFigures(member: _member, canViewActivity: canViewActivity),
            if (widget.showsSource) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Ventes du jour enregistrées sur ce téléphone.',
                style: note,
              ),
            ],
            gap,
          ],
          const SectionHeader('Informations'),
          if (!_member.isActive)
            if (memberStatus(_member) case (final label, final tone))
              DefinitionRow(
                label: 'Statut',
                value: capitalized(label),
                valueColor: tone.colorIn(context),
              ),
          DefinitionRow(label: 'Rôle', value: _member.role.label),
          DefinitionRow(
            label: 'Code PIN',
            value: isPinSet ? 'Défini' : 'En attente d’activation',
            valueColor: isPinSet ? colors.success : colors.warning,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(roleDescription(_member.role), style: note),
          if (!_member.isOwner) ...[
            gap,
            const SectionHeader('Gestion'),
            if (canViewActivity)
              LinkRow(
                icon: AppIcons.clock,
                title: 'Voir son activité',
                subtitle: 'Ventes, caisse, changements',
                onTap: () => _start(_openActivity),
              ),
            if (_member.isActive) ...[
              LinkRow(
                icon: AppIcons.pencilSimple,
                title: 'Modifier le nom ou le rôle',
                onTap: () => _start(() => editMember(context, ref, _member)),
              ),
              LinkRow(
                icon: AppIcons.lockSimple,
                title: 'Réinitialiser le code PIN',
                subtitle: _member.pinSet
                    ? 'Code oublié ou bloqué'
                    : 'Nouveau code d’activation',
                isLoading: _writing == _Write.reset,
                onTap: () => _start(
                  () => resetMemberPin(
                    context,
                    ref,
                    _member,
                    onBusy: _marks(_Write.reset),
                  ),
                ),
              ),
            ] else
              LinkRow(
                icon: AppIcons.arrowsClockwise,
                title: 'Réactiver ${_member.displayName}',
                subtitle: 'Son code PIN fonctionnera de nouveau',
                isLoading: _writing == _Write.reactivate,
                onTap: () => _start(
                  () => reactivateMember(
                    context,
                    ref,
                    _member,
                    onBusy: _marks(_Write.reactivate),
                  ),
                ),
              ),
            if (_member.isActive) ...[
              gap,
              const SectionHeader('Zone sensible'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${_member.displayName} ne pourra plus ouvrir de session. Ses '
                'ventes restent dans l’historique, et vous pourrez le '
                'réactiver.',
                style: note,
              ),
              const SizedBox(height: AppSpacing.sm),
              PrimaryButton(
                label: 'Désactiver ${_member.displayName}',
                isDangerous: true,
                height: 54,
                isLoading: _writing == _Write.deactivate,
                onPressed: () => _start(
                  () => deactivateMember(
                    context,
                    ref,
                    _member,
                    onBusy: _marks(_Write.deactivate),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Ventes du jour et leur nombre (cet appareil), et heure de la dernière vente
/// (serveur ; absente hors ligne, en erreur ou sans la formule).
class _TodayFigures extends ConsumerWidget {
  const _TodayFigures({required this.member, required this.canViewActivity});

  final StoreMember member;
  final bool canViewActivity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(memberTodayStatsProvider(member.id)).value;
    final online = ref.watch(isOnlineProvider).value ?? false;
    final withLast =
        online &&
        canViewActivity &&
        ref.watch(entitlementsProvider).can(PlanFeature.employeeActivity);
    final last = withLast
        ? ref.watch(memberLastSaleProvider(member.id)).value
        : null;
    final total = stats?.totalAmount ?? Decimal.zero;
    final figures = [
      (
        label: 'Ventes aujourd’hui',
        value: formatAmount(total),
        spoken: formatFcfa(total),
      ),
      (
        label: 'Nombre',
        value: '${stats?.saleCount ?? 0}',
        spoken: '${stats?.saleCount ?? 0}',
      ),
      if (last != null)
        (
          label: 'Dernière',
          value: _lastTime(last.at),
          spoken: _lastTime(last.at),
        ),
    ];
    if (context.hasLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final f in figures)
            DefinitionRow(
              label: f.label,
              value: f.value,
              semanticsLabel: '${f.label} : ${f.spoken}',
            ),
        ],
      );
    }
    final colors = AppColors.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, f) in figures.indexed)
            Expanded(
              flex: i == 0 ? 5 : 4,
              child: Semantics(
                label: '${f.label} : ${f.spoken}',
                container: true,
                excludeSemantics: true,
                child: Container(
                  padding: EdgeInsets.only(
                    left: i == 0 ? 0 : AppSpacing.s12,
                    right: AppSpacing.s12,
                  ),
                  decoration: i == 0
                      ? null
                      : BoxDecoration(
                          border: Border(
                            left: BorderSide(color: colors.border),
                          ),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          f.label,
                          style: AppTypography.metaRegular.copyWith(
                            color: colors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          f.value,
                          style: AppTypography.figureSmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Heure si la vente est d'aujourd'hui, sinon la date courte.
  static String _lastTime(DateTime at) {
    final local = at.toLocal();
    return DateFormat(
      DateUtils.isSameDay(local, clock.now()) ? 'HH:mm' : 'd MMM',
      'fr_FR',
    ).format(local);
  }
}
