import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/category.dart';
import '../providers/category_providers.dart';
import '../widgets/category_sheet.dart';

/// Gestion des catégories : le nombre de produits de chacune ; le crayon
/// renomme ou supprime, impact annoncé.
class CategoriesPage extends ConsumerWidget {
  /// Crée la page des catégories.
  const CategoriesPage({super.key});

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on CategoryNameTakenException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  /// « Modifier » : renommer ou supprimer (suppression confirmée).
  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Category category,
    int productCount,
  ) async {
    final result = await showCategoryEditSheet(
      context,
      name: category.name,
      productCount: productCount,
    );
    if (!context.mounted) return;
    switch (result) {
      case CategoryRenamed(:final name) when name != category.name:
        await _run(
          context,
          () => ref
              .read(categoryEditorProvider.notifier)
              .rename(category.id, name),
        );
      case CategoryDeleteRequested():
        await _delete(context, ref, category, productCount);
      case _:
        break;
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Category category,
    int productCount,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Supprimer « ${category.name} » ?',
      message: productCount == 0
          ? 'Cette catégorie ne contient aucun produit.'
          : 'Ses $productCount produit${productCount > 1 ? 's' : ''} '
                'passeront « sans catégorie ». Aucun produit n’est supprimé.',
      confirmLabel: 'Supprimer',
      isDangerous: true,
    );
    if (!confirmed) return;
    await ref.read(categoryEditorProvider.notifier).delete(category.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final counts =
        ref.watch(categoryProductCountsProvider).value ?? const <String, int>{};

    final categories = categoriesAsync.value ?? const <Category>[];
    void add() => unawaited(createCategory(context, ref));

    return Scaffold(
      appBar: const PageAppBar(title: 'Catégories'),
      body: categoriesAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonBox(height: 56),
        ),
        error: (_, _) => EmptyState(
          icon: AppIcons.warning,
          title: 'Impossible de charger les catégories',
          message: 'Réessayez dans un instant.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(categoriesProvider),
        ),
        data: (categories) => categories.isEmpty
            ? EmptyState(
                icon: AppIcons.tag,
                title: 'Aucune catégorie',
                message:
                    'Regroupez vos produits : Boissons, Alimentation… Vous les '
                    'trouverez plus vite au moment de vendre.',
                actionLabel: 'Ajouter une catégorie',
                actionIcon: AppIcons.plus,
                onAction: add,
              )
            : ContentWidth(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.lg,
                  ),
                  children: [
                    Text(
                      'Elles servent à trier vos écrans Vendre et Stock.',
                      style: AppTypography.body.copyWith(
                        color: AppColors.of(context).textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final category in categories)
                      _CategoryRow(
                        name: category.name,
                        count: counts[category.id] ?? 0,
                        onEdit: () => _edit(
                          context,
                          ref,
                          category,
                          counts[category.id] ?? 0,
                        ),
                      ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: categories.isEmpty
          ? null
          : BottomActionBar(
              child: ContentWidth.bottom(
                child: PrimaryButton(
                  label: 'Ajouter une catégorie',
                  icon: AppIcons.plus,
                  height: 58,
                  onPressed: add,
                ),
              ),
            ),
    );
  }
}

/// Catégorie : nom, nombre de produits, crayon. Toute la ligne ouvre
/// « Modifier la catégorie ».
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.count,
    required this.onEdit,
  });

  final String name;
  final int count;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Modifier $name, $count ${count <= 1 ? 'produit' : 'produits'}',
    button: true,
    excludeSemantics: true,
    onTap: onEdit,
    child: IconRow(
      leading: const IconTile(AppIcons.tag, size: 44),
      title: name,
      subtitle: '$count ${count <= 1 ? 'produit' : 'produits'}',
      trailing: SizedBox.square(
        dimension: AppSpacing.minTapTarget,
        child: Icon(
          AppIcons.pencilSimple,
          size: 22,
          color: AppColors.of(context).textPrimary,
        ),
      ),
      onTap: onEdit,
    ),
  );
}
