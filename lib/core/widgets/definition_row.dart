import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Ligne d'un récapitulatif (caisse, détails) : libellé à gauche en texte
/// secondaire, valeur à droite.
class DefinitionRow extends StatelessWidget {
  /// Crée la ligne.
  const DefinitionRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.color,
    this.valueColor,
    this.showDivider = false,
    this.semanticsLabel,
    super.key,
  });

  /// Libellé.
  final String label;

  /// Valeur affichée (montant formaté, texte court).
  final String value;

  /// Ligne de total : libellé en gras, valeur en grand chiffre.
  final bool emphasized;

  /// Couleur sémantique du libellé et de la valeur (écart, erreur).
  final Color? color;

  /// Couleur de la valeur seule (marge) ; prime sur [color].
  final Color? valueColor;

  /// Filet sous la ligne ; sans filet par défaut.
  final bool showDivider;

  /// Lecture d'écran (ex. « plus 40 175 FCFA ») ; par défaut libellé et
  /// valeur.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strong = emphasized || color != null;
    return Semantics(
      container: true,
      label: semanticsLabel ?? '$label : $value',
      excludeSemantics: true,
      child: Container(
        constraints: BoxConstraints(
          minHeight: emphasized ? AppSpacing.minTapTarget : 34,
        ),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: showDivider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: colors.border)),
              )
            : null,
        // Trop long pour une ligne (petit écran, texte agrandi) : la valeur
        // passe dessous, entière.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s12,
          children: [
            Text(
              label,
              style: (strong ? AppTypography.label : AppTypography.body)
                  .copyWith(
                    color:
                        color ??
                        (emphasized
                            ? colors.textPrimary
                            : colors.textSecondary),
                  ),
            ),
            Text(
              value,
              textAlign: TextAlign.end,
              style:
                  (emphasized
                          ? AppTypography.figureLarge
                          : AppTypography.weight(AppTypography.label, 800))
                      .copyWith(
                        color: valueColor ?? color ?? colors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
