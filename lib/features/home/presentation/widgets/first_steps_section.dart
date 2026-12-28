import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/key_decoration.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/widgets/index.dart';
import '../../../cash_register/presentation/providers/cash_register_providers.dart';
import '../../../cash_register/presentation/pages/open_cash_session_page.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../providers/home_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';

/// Avancement des « Premiers pas » : produit créé, caisse déjà ouverte,
/// vente faite. `null` tant qu'une des données n'est pas connue.
typedef FirstSteps = ({bool product, bool register, bool sale});

/// Lit l'avancement des premiers pas depuis les données existantes (rien
/// n'est enregistré à part).
FirstSteps? watchFirstSteps(WidgetRef ref) {
  final products = ref.watch(stockProductsProvider).value;
  final active = ref.watch(activeCashSessionProvider);
  final history = ref.watch(localCashSessionHistoryProvider).value;
  final hasSale = ref.watch(hasAnySaleProvider).value;
  if (products == null || !active.hasValue || history == null) return null;
  if (hasSale == null) return null;
  // Une vente suppose un produit et une caisse ouverte : après une
  // reconnexion, les sessions passées ne sont pas rechargées sur le
  // téléphone, mais les ventes le sont.
  return (
    product: products.isNotEmpty || hasSale,
    register: active.value != null || history.isNotEmpty || hasSale,
    sale: hasSale,
  );
}

/// Avancement à afficher sur l'accueil ; `null` quand « Premiers pas » n'y est
/// pas : masqués, terminés, pas encore lus, ou opérateur qui ne gère pas le
/// catalogue (la mise en route ne le concerne pas).
FirstSteps? watchShownFirstSteps(WidgetRef ref) {
  final steps = watchFirstSteps(ref);
  // Pas encore lu : supposé masqué, pour éviter une apparition fugace.
  final hidden = ref.watch(firstStepsHiddenProvider).value ?? true;
  final canSetUp = ref
      .watch(permissionsProvider)
      .can(AppPermission.catalogEdit);
  if (steps == null || hidden || !canSetUp) return null;
  return steps.product && steps.register && steps.sale ? null : steps;
}

/// « Premiers pas » de l'accueil : produit, caisse, première vente. Chaque
/// étape à faire mène à son action ; la section disparaît après la première
/// vente.
class FirstStepsSection extends ConsumerWidget {
  /// Crée la section pour [steps].
  const FirstStepsSection({required this.steps, super.key});

  /// Avancement, d'après [watchShownFirstSteps].
  final FirstSteps steps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = [steps.product, steps.register, steps.sale];
    // Étape en cours : la première pas encore faite.
    final current = done.indexOf(false);
    // Une vente demande une caisse ouverte : refermée depuis, elle passe avant.
    final session = ref.watch(activeCashSessionProvider);
    final reopen = steps.register && session.hasValue && session.value == null;
    final rows = [
      (
        title: 'Ajouter un premier produit',
        detail: 'Nom et prix suffisent',
        button: 'Ajouter un produit',
        icon: AppIcons.plus,
        action: () => context.push(Routes.productNew),
      ),
      (
        title: 'Ouvrir la caisse',
        detail: 'Avec votre fond de caisse',
        button: 'Ouvrir la caisse',
        icon: AppIcons.money,
        action: () => showOpenCashSession(context),
      ),
      (
        title: 'Faire une première vente',
        detail: 'Même une vente d’essai',
        button: 'Nouvelle vente',
        icon: AppIcons.plus,
        action: () => StatefulNavigationShell.of(
          context,
        ).goBranch(ShellBranch.sale.index),
      ),
    ];

    final button = rows[reopen && current == 2 ? 1 : current];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Premiers pas',
          trailing: '${done.where((d) => d).length} sur 3',
        ),
        for (final (i, row) in rows.indexed) ...[
          _StepRow(
            number: i + 1,
            title: row.title,
            detail: row.detail,
            isDone: done[i],
            isCurrent: i == current,
            onTap: done[i] ? null : row.action,
          ),
          const Divider(height: 1),
        ],
        const SizedBox(height: 18),
        PrimaryButton(
          label: button.button,
          icon: button.icon,
          height: AppSpacing.buttonHeight,
          onPressed: button.action,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: () => ref.read(firstStepsHiddenProvider.notifier).hide(),
          child: const Text('Masquer les premiers pas'),
        ),
        Text(
          'Revoir le tutoriel depuis Paramètres',
          textAlign: TextAlign.center,
          style: AppTypography.metaRegular.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.detail,
    required this.isDone,
    required this.isCurrent,
    required this.onTap,
  });

  final int number;
  final String title;
  final String detail;
  final bool isDone;
  final bool isCurrent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: onTap != null,
      label: isDone ? '$title, fait' : '$title, étape $number sur 3',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? colors.successSubtle
                        : isCurrent
                        ? colors.actionSubtle
                        : colors.surfaceSunken,
                  ),
                  child: isDone
                      ? Icon(AppIcons.check, size: 20, color: colors.success)
                      : Text(
                          '$number',
                          textScaler: TextScaler.noScaling,
                          style: AppTypography.weight(AppTypography.label, 800)
                              .copyWith(
                                color: isCurrent
                                    ? colors.onActionSubtle
                                    : colors.textSecondary,
                              ),
                        ),
                ),
                const SizedBox(width: AppSpacing.s12),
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
                      Text(
                        isDone ? 'Fait' : detail,
                        style: AppTypography.metaRegular.copyWith(
                          color: isDone ? colors.success : colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
                  for (final goods in Goods.values)
                    Container(
                      width: 84,
                      height: 88,
                      padding: const EdgeInsets.only(bottom: 4),
                      alignment: Alignment.center,
                      decoration: KeyDecoration(
                        face: colors.surfaceSunken,
                        edgeColor: colors.keyEdge,
                        borderColor: colors.keyBorder,
                      ),
                      child: GoodsPictogram(goods),
                    ),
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
