import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/router/app_router.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';

/// Bandeau « N opérations à vérifier » en tête de « Équipe » : la seule
/// surface teintée de l'écran. Rien tant que le nombre n'est pas connu
/// (hors ligne, erreur) ou s'il est nul.
class ReviewBanner extends ConsumerWidget {
  /// Crée le bandeau.
  const ReviewBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed =
        ref.watch(permissionsProvider).can(AppPermission.activityView) &&
        ref.watch(entitlementsProvider).can(PlanFeature.employees);
    if (!allowed) return const SizedBox.shrink();
    final review = ref.watch(operationsToReviewCountProvider);
    if (review == null || review.count == 0) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    final count = review.more ? '${review.count}+' : '${review.count}';
    final title = review.count == 1 && !review.more
        ? '1 opération à vérifier'
        : '$count opérations à vérifier';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Material(
        color: colors.warningSubtle,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSurface),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(Routes.operationsToReview),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: colors.warning),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.bodyStrong.copyWith(
                          color: colors.warning,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Faites hors ligne pendant un changement '
                        'd’utilisateur',
                        style: AppTypography.metaRegular.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.warning),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Raccourcis de « Équipe » : Activité (qui a fait quoi) et Appareils,
/// chacun selon sa permission. Visibles hors ligne : les écrans ouverts le
/// disent eux-mêmes.
class TeamShortcuts extends ConsumerWidget {
  /// Crée les raccourcis.
  const TeamShortcuts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final activity = permissions.can(AppPermission.activityView);
    final devices = permissions.can(AppPermission.devicesRevoke);
    if (!activity && !devices) return const SizedBox.shrink();
    final deviceCount = devices
        ? ref.watch(devicesProvider).value?.where((d) => d.isActive).length
        : null;
    final cards = [
      if (activity)
        _ShortcutCard(
          icon: Icons.monitor_heart_outlined,
          title: 'Activité',
          subtitle: 'Qui a fait quoi',
          onTap: () async {
            if (await requireFeature(
                  context,
                  ref,
                  PlanFeature.employeeActivity,
                ) &&
                context.mounted) {
              unawaited(context.push(Routes.activity));
            }
          },
        ),
      if (devices)
        _ShortcutCard(
          icon: Icons.smartphone_outlined,
          title: 'Appareils',
          subtitle: switch (deviceCount) {
            null || 0 => 'Téléphones connectés à la boutique',
            1 => '1 téléphone',
            final n => '$n téléphones',
          },
          onTap: () => context.push(Routes.devices),
        ),
    ];
    // Deux cartes côte à côte, de même hauteur ; une seule prend la largeur.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, card) in cards.indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: card),
            ],
          ],
        ),
      ),
    );
  }
}

/// Carte de raccourci de « Équipe » : icône cacao en haut, titre et
/// précision dessous, toute la carte se touche.
class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: colors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSurface),
            side: BorderSide(color: colors.border),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(child: Icon(icon, color: colors.actionText)),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: AppTypography.bodyStrong.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne à icône, titre, sous-titre et chevron (raccourcis, gestion).
class ShortcutRow extends StatelessWidget {
  /// Crée la ligne.
  const ShortcutRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  /// Icône à gauche.
  final IconData icon;

  /// Titre.
  final String title;

  /// Précision sous le titre.
  final String? subtitle;

  /// Action.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final subtitle = this.subtitle;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(icon, color: colors.textSecondary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.bodyStrong.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTypography.metaRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
