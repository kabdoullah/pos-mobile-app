import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../app/theme/key_decoration.dart';
import 'stroke_icon.dart';
import 'primary_button.dart';

/// État vide d'une liste ou d'une page : une icône posée sur une touche au
/// repos, un titre, une phrase et l'action pour commencer. Aligné à gauche,
/// centré en hauteur.
class EmptyState extends StatelessWidget {
  /// Crée un état vide.
  const EmptyState({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.graphic,
    super.key,
  }) : assert(
         (icon == null) != (graphic == null),
         'Fournir soit une icône, soit un pictogramme dessiné.',
       );

  /// Icône à afficher.
  final IconData? icon;

  /// Pictogramme dessiné à la place de [icon] (ex. [PackageIcon]).
  final Widget? graphic;

  /// Texte du titre.
  final String title;

  /// Texte du message descriptif.
  final String message;

  /// Libellé du bouton d'action optionnel.
  final String? actionLabel;

  /// Callback au tap sur le bouton d'action.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: ExcludeSemantics(
                  child: Container(
                    width: 84,
                    height: 88,
                    padding: const EdgeInsets.only(bottom: 4),
                    alignment: Alignment.center,
                    decoration: KeyDecoration(
                      face: colors.surfaceSunken,
                      edgeColor: colors.keyEdge,
                      borderColor: colors.keyBorder,
                    ),
                    child:
                        graphic ??
                        Icon(icon, size: 35, color: colors.selectedBorder),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.stepTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppTypography.body.copyWith(
                  fontSize: 17,
                  color: colors.textSecondary,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.s20),
                PrimaryButton(label: actionLabel!, onPressed: onAction),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
