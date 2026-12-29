import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';

/// Bandeau « N opérations à vérifier » en tête de « Équipe ». Rien tant que le
/// nombre n'est pas connu (hors ligne, erreur) ou s'il est nul.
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
    final count = review.more ? '${review.count}+' : '${review.count}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: NoticeBanner(
        tone: StatusTone.warning,
        title: review.count == 1 && !review.more
            ? '1 opération à vérifier'
            : '$count opérations à vérifier',
        message: 'Faites hors ligne pendant un changement d’utilisateur.',
        actionLabel: 'Voir les opérations',
        onAction: () => unawaited(context.push(Routes.operationsToReview)),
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
    final deviceCount = devices
        ? ref.watch(devicesProvider).value?.where((d) => d.isActive).length
        : null;
    return Column(
      children: [
        if (activity)
          LinkRow(
            icon: AppIcons.clock,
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
          LinkRow(
            icon: AppIcons.deviceMobile,
            title: 'Appareils',
            subtitle: switch (deviceCount) {
              null || 0 => 'Téléphones connectés à la boutique',
              1 => '1 téléphone',
              final n => '$n téléphones',
            },
            onTap: () => context.push(Routes.devices),
          ),
      ],
    );
  }
}
