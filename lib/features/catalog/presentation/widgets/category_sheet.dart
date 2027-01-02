import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/category.dart';
import '../providers/category_providers.dart';

/// Longueur maximale d'un nom de catégorie (colonne serveur : 60).
const categoryNameMaxLength = 60;

/// Demande un nom de catégorie. Retourne le nom saisi (sans espaces autour),
/// ou `null` si l'utilisateur ferme.
Future<String?> showNewCategorySheet(BuildContext context) => showAppSheet(
  context: context,
  builder: (_) => const _CategorySheet(
    title: 'Nouvelle catégorie',
    initialName: '',
    confirmLabel: 'Créer',
  ),
);

/// Demande un nom et crée la catégorie. Retourne son id, ou `null` si
/// l'utilisateur ferme ou si le nom est déjà pris (dit par un message).
Future<String?> createCategory(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final editor = ref.read(categoryEditorProvider.notifier);
  final name = await showNewCategorySheet(context);
  if (name == null) return null;
  try {
    return (await editor.create(name)).id;
  } on CategoryNameTakenException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    return null;
  }
}

/// Choix fait dans « Modifier la catégorie ».
sealed class CategoryEditResult {
  const CategoryEditResult();
}

/// Nouveau nom à enregistrer.
final class CategoryRenamed extends CategoryEditResult {
  /// Crée le résultat pour [name].
  const CategoryRenamed(this.name);

  /// Nom saisi (sans espaces autour).
  final String name;
}

/// Suppression demandée (à confirmer par l'appelant).
final class CategoryDeleteRequested extends CategoryEditResult {
  /// Crée le résultat.
  const CategoryDeleteRequested();
}

/// « Modifier la catégorie » : renommer, avec l'impact annoncé ([productCount]
/// produits), ou demander la suppression. `null` si fermé sans choix.
Future<CategoryEditResult?> showCategoryEditSheet(
  BuildContext context, {
  required String name,
  required int productCount,
}) async {
  final result = await showAppSheet<Object>(
    context: context,
    builder: (_) => _CategorySheet(
      title: 'Modifier la catégorie',
      initialName: name,
      confirmLabel: 'Enregistrer',
      message: productCount == 0
          ? 'Aucun produit dans cette catégorie.'
          : productCount == 1
          ? '1 produit est dans cette catégorie.'
          : '$productCount produits sont dans cette catégorie.',
      canDelete: true,
    ),
  );
  return switch (result) {
    final String newName => CategoryRenamed(newName),
    CategoryDeleteRequested() => const CategoryDeleteRequested(),
    _ => null,
  };
}

class _CategorySheet extends StatefulWidget {
  const _CategorySheet({
    required this.title,
    required this.initialName,
    required this.confirmLabel,
    this.message,
    this.canDelete = false,
  });

  final String title;
  final String initialName;
  final String confirmLabel;
  final String? message;
  final bool canDelete;

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: AppSpacing.s20,
          bottom: math.max(26, MediaQuery.paddingOf(context).bottom),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md, right: 6),
              child: AppSheetHeader(
                title: widget.title,
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.s12,
                AppSpacing.md,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  AppTextField(
                    label: 'Nom',
                    hint: 'Ex. : Boissons',
                    controller: _controller,
                    autofocus: true,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(categoryNameMaxLength),
                    ],
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                  if (message != null)
                    Text(
                      message,
                      style: AppTypography.body.copyWith(
                        color: AppColors.of(context).textSecondary,
                      ),
                    ),
                  PrimaryButton(
                    label: widget.confirmLabel,
                    height: 58,
                    onPressed: _controller.text.trim().isEmpty ? null : _submit,
                  ),
                  if (widget.canDelete)
                    PrimaryButton(
                      label: 'Supprimer la catégorie',
                      icon: AppIcons.trash,
                      isDangerous: true,
                      onPressed: () => Navigator.of(
                        context,
                      ).pop(const CategoryDeleteRequested()),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
