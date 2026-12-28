import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../providers/category_providers.dart';
import 'category_sheet.dart';

/// Catégorie d'un produit en touches, avec la création sur place. Toucher la
/// catégorie choisie la retire.
class CategoryChoice extends ConsumerWidget {
  /// Crée le choix ; [value] `null` = sans catégorie.
  const CategoryChoice({
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Catégorie choisie.
  final String? value;

  /// Nouvelle catégorie choisie (`null` = sans catégorie).
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          'Catégorie',
          style: AppTypography.weight(
            AppTypography.meta,
            700,
          ).copyWith(color: AppColors.of(context).textPrimary),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final category in categories)
              QuickChoiceButton(
                label: category.name,
                isSelected: category.id == value,
                onTap: () =>
                    onChanged(category.id == value ? null : category.id),
              ),
            QuickChoiceButton(
              label: '+ Nouvelle',
              isSelected: false,
              onTap: () => unawaited(_create(context, ref)),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final id = await createCategory(context, ref);
    if (id != null && context.mounted) onChanged(id);
  }
}
