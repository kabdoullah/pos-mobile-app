import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'key_label.dart';
import 'key_surface.dart';

/// Choix rapide (montant proposé, motif, filtre) : petite touche plate de 44,
/// or pâle cerclée de cacao une fois choisie. Largeur du contenu ; pour des
/// largeurs égales, l'envelopper dans un `Expanded`.
class QuickChoiceButton extends StatelessWidget {
  /// Crée le bouton.
  const QuickChoiceButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  /// Libellé.
  final String label;

  /// Choix actif.
  final bool isSelected;

  /// Appelé au toucher.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => KeySurface(
    onTap: onTap,
    isSelected: isSelected,
    edge: 0,
    radius: AppSpacing.radiusFilter,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: KeyLabel(
      label,
      style: AppTypography.weight(AppTypography.meta, 700).copyWith(
        color: AppColors.of(context).textPrimary,
        fontFeatures: AppTypography.tabularFigures,
      ),
    ),
  );
}
