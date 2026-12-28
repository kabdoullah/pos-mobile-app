import 'package:flutter/material.dart';

import 'button_frame.dart';
import '../../app/theme/app_spacing.dart';
import 'key_surface.dart';

/// Bouton d'action principal pleine largeur : touche cacao avec relief.
///
/// 52 pt de haut, 62 pour l'action fixée en bas de l'écran ([height]). Un seul
/// par écran. Gère les états en cours et inactif.
class PrimaryButton extends StatelessWidget {
  /// Crée un bouton principal.
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.loadingLabel,
    this.icon,
    this.trailingIcon,
    this.isDangerous = false,
    this.height = AppSpacing.buttonHeightSm,
    this.isProminent = false,
    super.key,
  });

  /// Hauteur : 52 ; `AppSpacing.buttonHeight` (62) pour l'action principale
  /// fixée en bas de l'écran.
  final double height;

  /// Libellé en grand (19) sur une touche de moins de 62.
  final bool isProminent;

  /// Action destructive (supprimer, vider) : touche claire cerclée de rouge,
  /// pour ne pas l'offrir comme l'action attendue.
  final bool isDangerous;

  /// Texte du bouton.
  final String label;

  /// Callback à l'appui sur le bouton. Si null, le bouton est désactivé.
  final VoidCallback? onPressed;

  /// Indique si le bouton est en état de chargement.
  final bool isLoading;

  /// Libellé affiché à côté de l'indicateur pendant le chargement (ex.
  /// « Connexion… ») ; sans lui, [label] reste affiché.
  final String? loadingLabel;

  /// Icône de début optionnelle.
  final IconData? icon;

  /// Icône de fin optionnelle (ex. flèche pour les actions directionnelles).
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) => ButtonFrame(
    label: label,
    onPressed: onPressed,
    isLoading: isLoading,
    loadingLabel: loadingLabel,
    icon: icon,
    trailingIcon: trailingIcon,
    height: height,
    isProminent: isProminent,
    tone: isDangerous ? KeyTone.danger : KeyTone.primary,
  );
}
