import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../cash_register/presentation/providers/cash_register_providers.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../providers/home_providers.dart';

/// Vrai pour une boutique toute neuve : ni produit, ni caisse jamais ouverte,
/// ni vente. Faux tant qu'une de ces données n'est pas lue, et pour qui ne gère
/// pas le catalogue.
///
/// Une vente compte à elle seule : après une reconnexion, les sessions de
/// caisse passées ne sont pas rechargées sur le téléphone, les ventes si.
bool watchIsNewStore(WidgetRef ref) {
  final products = ref.watch(stockProductsProvider).value;
  final active = ref.watch(activeCashSessionProvider);
  final history = ref.watch(localCashSessionHistoryProvider).value;
  final hasSale = ref.watch(hasAnySaleProvider).value;
  final canSetUp = ref
      .watch(permissionsProvider)
      .can(AppPermission.catalogEdit);
  return canSetUp &&
      (products?.isEmpty ?? false) &&
      active.hasValue &&
      active.value == null &&
      (history?.isEmpty ?? false) &&
      hasSale == false;
}

/// Boutique toute neuve, ni produit ni caisse ouverte : une seule chose à
/// faire, remplir la boutique.
class NewStoreView extends StatelessWidget {
  /// Crée la vue.
  const NewStoreView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final goods in const [
                    Goods.sack,
                    Goods.bottle,
                    Goods.soap,
                  ])
                    RestingKey(child: GoodsPictogram(goods)),
                ],
              ),
              const SizedBox(height: 22),
              Semantics(
                header: true,
                child: Text(
                  'Remplissez votre boutique',
                  style: AppTypography.stepTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Ajoutez un premier produit. Un nom et un prix suffisent pour '
                'commencer à vendre.',
                style: AppTypography.body.copyWith(
                  fontSize: 17,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.s20),
              PrimaryButton(
                label: 'Ajouter un produit',
                icon: AppIcons.plus,
                height: AppSpacing.buttonHeight,
                onPressed: () => context.push(Routes.productNew),
              ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Importer un fichier Excel',
                icon: AppIcons.fileText,
                onPressed: () => context.push(Routes.productImport),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
