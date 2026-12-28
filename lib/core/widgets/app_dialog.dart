import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'primary_button.dart';
import 'secondary_button.dart';

/// Dialogue : titre, message en `textSecondary`, contenu libre, puis les
/// actions empilées pleine largeur (l'action principale en haut, « Annuler »
/// dessous).
///
/// Le cadre vient du `DialogTheme` ; sur iPhone, les coins sont plus ronds et
/// le titre plus petit.
class AppDialog extends StatelessWidget {
  /// Crée un dialogue.
  const AppDialog({
    required this.title,
    required this.actions,
    this.message,
    this.body = const [],
    super.key,
  });

  /// Titre, formulé comme une question pour une confirmation.
  final String title;

  /// Phrase d'explication sous le titre.
  final String? message;

  /// Contenu supplémentaire entre le message et les actions.
  final List<Widget> body;

  /// Actions empilées de haut en bas.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final message = this.message;
    final isApple = Theme.of(context).platform == TargetPlatform.iOS;
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
      shape: isApple
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusDialogIos),
              side: BorderSide(color: colors.border),
            )
          : null,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s20,
          AppSpacing.lg,
          AppSpacing.s20,
          AppSpacing.s20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppTypography.dialogTitle.copyWith(
                color: colors.textPrimary,
                fontSize: isApple ? 19 : null,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppTypography.body.copyWith(color: colors.textSecondary),
              ),
            ],
            for (final child in body) ...[
              const SizedBox(height: AppSpacing.s12),
              child,
            ],
            const SizedBox(height: AppSpacing.s20),
            for (final (i, action) in actions.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              action,
            ],
          ],
        ),
      ),
    );
  }
}

/// Action secondaire d'un dialogue (Annuler, Revenir, Fermer) : touche claire
/// pleine largeur, sous l'action principale.
class AppDialogTextAction extends StatelessWidget {
  /// Crée une action secondaire.
  const AppDialogTextAction({
    required this.label,
    required this.onPressed,
    this.isDangerous = false,
    super.key,
  });

  /// Libellé.
  final String label;

  /// Callback ; null désactive le bouton.
  final VoidCallback? onPressed;

  /// Action destructrice (suppression) : touche cerclée de rouge.
  final bool isDangerous;

  @override
  Widget build(BuildContext context) => isDangerous
      ? PrimaryButton(label: label, onPressed: onPressed, isDangerous: true)
      : SecondaryButton(label: label, onPressed: onPressed);
}
