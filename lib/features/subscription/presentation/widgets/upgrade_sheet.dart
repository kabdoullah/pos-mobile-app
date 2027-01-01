import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/subscription.dart';
import '../providers/subscription_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';

/// Vrai si [feature] est accessible ; sinon explique la formule nécessaire
/// et propose la page des abonnements (ADR-0017).
///
/// Point d'entrée unique des écrans : aucun widget ne compare lui-même des
/// formules ou des prix.
Future<bool> requireFeature(
  BuildContext context,
  WidgetRef ref,
  PlanFeature feature,
) async {
  if (ref.read(entitlementsProvider).can(feature)) return true;
  await showAppSheet<void>(
    context: context,
    // Le second appui d'un double appui refermerait la feuille.
    isDismissible: false,
    builder: (_) => UpgradeSheet(feature: feature),
  );
  return false;
}

/// Feuille « Fonctionnalité réservée » : ce qui est bloqué, la formule qui
/// le débloque et son prix, et le chemin vers la souscription.
class UpgradeSheet extends ConsumerWidget {
  /// Crée la feuille pour [feature].
  const UpgradeSheet({required this.feature, super.key});

  /// Fonctionnalité demandée.
  final PlanFeature feature;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final canSubscribe = ref
        .watch(permissionsProvider)
        .can(AppPermission.subscriptionManage);
    final offer = ref
        .watch(subscriptionCatalogProvider)
        .value
        ?.cheapestWith(feature);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            AppSheetHeader(
              title: feature.label,
              onClose: () => popOnce<void>(context),
            ),
            Text(
              // Aucune formule en vente ne l'inclut (formule retirée de la
              // vente, catalogue absent) : pas de nom de formule inventé.
              offer == null
                  ? 'Cette fonction n’est pas incluse dans votre formule. '
                        'Vos ventes et vos données restent accessibles.'
                  : 'Cette fonction fait partie de la formule ${offer.name}. '
                        'Vos ventes et vos données restent accessibles.',
              style: AppTypography.body.copyWith(color: colors.textSecondary),
            ),
            if (offer != null)
              // Texte agrandi : le prix passe sous le nom, entier.
              MergeSemantics(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.s12,
                  children: [
                    Text(
                      offer.name,
                      style: AppTypography.bodyStrong.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      '${formatFcfa(offer.price)} par mois',
                      style: AppTypography.figureLarge.copyWith(
                        color: colors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                // Changer de formule : réservé à qui gère l'abonnement.
                if (canSubscribe)
                  PrimaryButton(
                    label: 'Voir les formules',
                    height: 58,
                    onPressed: () {
                      final router = GoRouter.of(context);
                      popOnce<void>(context);
                      unawaited(router.push(Routes.subscription));
                    },
                  ),
                TextButton(
                  onPressed: () => popOnce<void>(context),
                  child: Text(canSubscribe ? 'Plus tard' : 'Fermer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
