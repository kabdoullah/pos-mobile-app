import 'package:flutter/material.dart';

import 'button_frame.dart';
import '../../app/theme/app_spacing.dart';
import 'key_surface.dart';

/// Bouton d'action secondaire pleine largeur : touche claire avec relief.
///
/// Pour les actions moins importantes comme Annuler ou Retour.
class SecondaryButton extends StatelessWidget {
  /// Crée un bouton secondaire.
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.height = AppSpacing.buttonHeightSm,
    super.key,
  });

  /// Hauteur : 52 ; `AppSpacing.buttonHeight` (62) pour l'action principale
  /// fixée en bas de l'écran.
  final double height;

  /// Texte du bouton.
  final String label;

  /// Callback à l'appui sur le bouton. Si null, le bouton est désactivé.
  final VoidCallback? onPressed;

  /// Indique si le bouton est en état de chargement.
  final bool isLoading;

  /// Icône de début optionnelle.
  final IconData? icon;

  @override
  Widget build(BuildContext context) => ButtonFrame(
    label: label,
    onPressed: onPressed,
    isLoading: isLoading,
    icon: icon,
    height: height,
    tone: KeyTone.neutral,
  );
}
