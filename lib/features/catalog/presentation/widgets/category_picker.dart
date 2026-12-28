import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../domain/entities/category.dart';
import '../providers/category_providers.dart';
import 'category_sheet.dart';

/// Valeur interne de l'entrée « Nouvelle catégorie… ».
const _newCategory = '__new__';

/// Sélecteur de catégorie du formulaire produit, avec création en place.
///
/// Même présentation que `AppTextField` : libellé au-dessus, texte courant.
class CategoryPicker extends ConsumerStatefulWidget {
  /// Crée le sélecteur ; [value] `null` = sans catégorie.
  const CategoryPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Catégorie sélectionnée.
  final String? value;

  /// Nouvelle catégorie choisie (`null` = sans catégorie).
  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends ConsumerState<CategoryPicker> {
  // Change à chaque choix de « Nouvelle catégorie… » : le champ est recréé
  // et n'affiche jamais cette entrée comme valeur.
  int _resets = 0;

  Future<void> _createAndSelect() async {
    setState(() => _resets++);
    final id = await createCategory(context, ref);
    if (id != null && mounted) widget.onChanged(id);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    // Catégorie supprimée entre-temps : on affiche « Aucune ».
    final value = widget.value;
    final selected = categories.any((c) => c.id == value) ? value : null;
    final itemStyle = AppTypography.body.copyWith(color: colors.textPrimary);
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
      borderSide: BorderSide(color: color, width: width),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Catégorie',
          style: AppTypography.weight(
            AppTypography.meta,
            700,
          ).copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 6),
        // DropdownMenu (Material 3) : menu ancré à la largeur du champ, au
        // lieu du menu de DropdownButton qui déborde du bord de l'écran.
        DropdownMenu<String?>(
          // Clé : recrée le champ quand la sélection change de l'extérieur,
          // ou après « Nouvelle catégorie… ».
          key: ValueKey((selected, _resets)),
          initialSelection: selected,
          expandedInsets: EdgeInsets.zero,
          requestFocusOnTap: false,
          textStyle: AppTypography.weight(
            AppTypography.body,
            600,
          ).copyWith(color: colors.textPrimary),
          trailingIcon: const Icon(AppIcons.caretDown, size: 20),
          selectedTrailingIcon: const Icon(AppIcons.caretUp, size: 20),
          menuHeight: 360,
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: colors.surface,
            isDense: true,
            constraints: const BoxConstraints(
              minHeight: AppSpacing.inputHeight,
            ),
            contentPadding: const EdgeInsets.only(
              left: 14,
              top: 14,
              bottom: 14,
            ),
            suffixIconConstraints: const BoxConstraints(
              maxWidth: 40,
              maxHeight: AppSpacing.minTapTarget,
            ),
            enabledBorder: border(colors.borderStrong, 1.5),
            focusedBorder: border(colors.textPrimary, 2),
          ),
          menuStyle: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(colors.surface),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
              ),
            ),
          ),
          dropdownMenuEntries: [
            DropdownMenuEntry<String?>(
              value: null,
              label: 'Aucune',
              style: MenuItemButton.styleFrom(textStyle: itemStyle),
            ),
            for (final category in categories)
              DropdownMenuEntry<String?>(
                value: category.id,
                label: category.name,
                style: MenuItemButton.styleFrom(textStyle: itemStyle),
              ),
            DropdownMenuEntry<String?>(
              value: _newCategory,
              label: '+ Nouvelle catégorie…',
              style: MenuItemButton.styleFrom(
                foregroundColor: colors.actionText,
                textStyle: AppTypography.weight(itemStyle, 700),
              ),
            ),
          ],
          onSelected: (id) {
            if (id == _newCategory) {
              unawaited(_createAndSelect());
              return;
            }
            widget.onChanged(id);
          },
        ),
      ],
    );
  }
}
