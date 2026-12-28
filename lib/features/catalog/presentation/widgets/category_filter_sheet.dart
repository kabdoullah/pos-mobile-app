import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/category.dart';

/// Choisit la catégorie qui filtre une liste. Retourne `null` si l'utilisateur
/// ferme, et un `id` nul pour « Toutes les catégories ».
Future<({String? id})?> showCategoryFilterSheet(
  BuildContext context, {
  required List<Category> categories,
  required String? selectedId,
}) => showAppSheet(
  context: context,
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.s20,
          6,
          AppSpacing.s12,
        ),
        child: AppSheetHeader(
          title: 'Catégorie',
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
      Flexible(
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            26 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            for (final (id, name) in [
              (null, 'Toutes les catégories'),
              for (final c in categories) (c.id, c.name),
            ])
              Semantics(
                selected: selectedId == id,
                child: IconRow(
                  leading: IconTile(
                    id == null ? AppIcons.squaresFour : AppIcons.tag,
                  ),
                  title: name,
                  trailing: selectedId == id
                      ? Icon(
                          AppIcons.check,
                          size: 22,
                          color: AppColors.of(context).selectedBorder,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop((id: id)),
                ),
              ),
          ],
        ),
      ),
    ],
  ),
);
