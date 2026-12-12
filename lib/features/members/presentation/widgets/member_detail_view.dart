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
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/widgets/profile_strip.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../../domain/entities/store_member.dart';
import '../member_flows.dart';
import '../member_labels.dart';
import '../providers/members_providers.dart';
import 'team_shortcuts.dart';

/// Fiche d'un employé : en-tête, ventes du jour, informations, gestion et
/// zone sensible. Partagée par la page (téléphone) et le panneau de droite
/// de « Équipe » (tablette).
class MemberDetailView extends ConsumerWidget {
  /// Crée la fiche de [member].
  const MemberDetailView({required this.member, super.key});

  /// Le membre affiché (lu dans `storeMembersProvider` par l'appelant).
  final StoreMember member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final (status, tone) = memberStatus(member);
    final permissions = ref.watch(permissionsProvider);
    final canViewActivity = permissions.can(AppPermission.activityView);
    final pinDefined = member.pinSet || member.isOwner;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              ProfileAvatar(name: member.displayName, size: 56, ring: false),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.displayName,
                      style: AppTypography.screenTitle.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        if (memberRoleLabel(member) case final role?)
                          Flexible(
                            child: Text(
                              '$role · ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.metaRegular.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        Flexible(
                          child: StatusIndicator(label: status, tone: tone),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!member.isOwner && permissions.can(AppPermission.salesViewAll))
          _TodayFigures(member: member, canViewActivity: canViewActivity),
        const OverlineHeader('Informations'),
        FlatList(
          children: [
            _InfoRow(
              label: 'Rôle',
              value:
                  '${member.role.label} : '
                  '${_lower(roleDescription(member.role))}',
            ),
            _InfoRow(
              label: 'Code PIN',
              value: pinDefined ? 'Défini' : 'En attente d’activation',
              valueColor: pinDefined ? null : colors.warning,
            ),
          ],
        ),
        if (!member.isOwner) ...[
          const SizedBox(height: AppSpacing.md),
          const OverlineHeader('Gestion'),
          FlatList(
            children: [
              if (canViewActivity)
                ShortcutRow(
                  icon: Icons.timeline_outlined,
                  title: 'Voir son activité',
                  subtitle: 'Ventes, caisse, changements',
                  onTap: () => _openActivity(context, ref),
                ),
              if (member.isActive) ...[
                ShortcutRow(
                  icon: Icons.edit_outlined,
                  title: 'Modifier le nom ou le rôle',
                  subtitle: 'Caissier ou gérant',
                  onTap: () => editMember(context, ref, member),
                ),
                ShortcutRow(
                  icon: Icons.key_outlined,
                  title: 'Réinitialiser le code PIN',
                  subtitle: member.pinSet
                      ? 'Code oublié ou bloqué : nouveau code d’activation'
                      : 'Nouveau code d’activation',
                  onTap: () => resetMemberPin(context, ref, member),
                ),
              ] else
                ShortcutRow(
                  icon: Icons.person_add_alt_1_outlined,
                  title: 'Réactiver ${member.displayName}',
                  subtitle: 'Son code PIN fonctionnera de nouveau',
                  onTap: () => reactivateMember(context, ref, member),
                ),
            ],
          ),
          if (member.isActive) _SensitiveZone(member: member),
        ],
      ],
    );
  }

  Future<void> _openActivity(BuildContext context, WidgetRef ref) async {
    if (!await ensureOnline(context, ref, action: 'L’activité') ||
        !context.mounted) {
      return;
    }
    if (await requireFeature(context, ref, PlanFeature.employeeActivity) &&
        context.mounted) {
      unawaited(
        context.push(
          Uri(
            path: Routes.activity,
            queryParameters: {'member': member.id},
          ).toString(),
        ),
      );
    }
  }
}

/// « Vend et encaisse » → « vend et encaisse » après « Caissier : ».
String _lower(String text) =>
    text.isEmpty ? text : text[0].toLowerCase() + text.substring(1);

/// AUJOURD'HUI, VENTES (ce téléphone, R1) et DERNIÈRE vente (serveur, R2 ;
/// masquée hors ligne, en erreur ou sans la formule).
class _TodayFigures extends ConsumerWidget {
  const _TodayFigures({required this.member, required this.canViewActivity});

  final StoreMember member;
  final bool canViewActivity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final stats = ref.watch(memberTodayStatsProvider(member.id)).value;
    final online = ref.watch(isOnlineProvider).value ?? false;
    final withLast =
        online &&
        canViewActivity &&
        ref.watch(entitlementsProvider).can(PlanFeature.employeeActivity);
    final last = withLast
        ? ref.watch(memberLastSaleProvider(member.id)).value
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Figure(
                  label: 'AUJOURD’HUI',
                  value: formatAmount(stats?.totalAmount ?? Decimal.zero),
                  unit: 'FCFA',
                ),
              ),
              Expanded(
                child: _Figure(
                  label: 'VENTES',
                  value: '${stats?.saleCount ?? 0}',
                  unit: 'aujourd’hui',
                ),
              ),
              if (last != null)
                Expanded(
                  child: _Figure(
                    label: 'DERNIÈRE',
                    value: _lastTime(last.at),
                    unit: _lastLabel(last),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ventes du jour enregistrées sur ce téléphone.',
            style: AppTypography.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  /// Heure si la vente est d'aujourd'hui, sinon la date courte.
  static String _lastTime(DateTime at) {
    final local = at.toLocal();
    final now = clock.now();
    final today =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    return DateFormat(today ? 'HH:mm' : 'd MMM', 'fr_FR').format(local);
  }

  static String _lastLabel(ActivityItem item) {
    final number = item.details['receipt_number'];
    return number is num ? 'Vente n° $number' : 'Vente';
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, required this.unit});

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.figureSmall.copyWith(
              color: colors.textPrimary,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
          Text(
            unit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.metaRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.metaRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTypography.body.copyWith(
                color: valueColor ?? colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Zone sensible » : ce que fait la désactivation, et le bouton, avec un
/// chargement sur place pendant l'écriture.
class _SensitiveZone extends ConsumerStatefulWidget {
  const _SensitiveZone({required this.member});

  final StoreMember member;

  @override
  ConsumerState<_SensitiveZone> createState() => _SensitiveZoneState();
}

class _SensitiveZoneState extends ConsumerState<_SensitiveZone> {
  bool _busy = false;

  Future<void> _deactivate() => deactivateMember(
    context,
    ref,
    widget.member,
    onBusy: (busy) {
      if (mounted) setState(() => _busy = busy);
    },
  );

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = widget.member.displayName;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OverlineHeader('Zone sensible'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              '$name ne pourra plus ouvrir de session. Ses ventes restent '
              'dans l’historique, et vous pourrez le réactiver.',
              style: AppTypography.metaRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _busy ? null : _deactivate,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.error,
                  side: BorderSide(color: colors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppSpacing.radiusControl,
                    ),
                  ),
                ),
                child: _busy
                    ? const AppLoadingIndicator.small()
                    : Text(
                        'Désactiver $name',
                        style: AppTypography.label.copyWith(
                          color: colors.error,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
