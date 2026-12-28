import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';

/// Recherche de l'écran Vendre, avec la touche « Scanner » à droite (scanner
/// plein écran).
class SaleSearchBar extends StatelessWidget {
  /// Crée la barre de recherche.
  const SaleSearchBar({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onScan,
    this.isCompact = false,
    super.key,
  });

  /// Contrôleur du champ de recherche.
  final TextEditingController controller;

  /// Focus du champ (la saisie manuelle d'un code le reprend).
  final FocusNode focusNode;

  /// Appelé à chaque modification du texte.
  final ValueChanged<String> onChanged;

  /// Ouvre le scanner.
  final VoidCallback onScan;

  /// Téléphone en paysage : 44 de haut, scanner sans libellé.
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final height = isCompact
        ? AppSpacing.minTapTarget
        : AppSpacing.searchHeight;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Le champ garde la place d'écrire : le libellé part en premier.
        final hasLabel =
            !isCompact && !context.hasLargeText && constraints.maxWidth >= 300;
        return Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: AppSearchBar(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                height: height,
                hintText: isCompact ? 'Chercher' : 'Nom ou code-barres',
              ),
            ),
            Tooltip(
              message: 'Scanner un code-barres',
              excludeFromSemantics: hasLabel,
              child: KeySurface(
                onTap: onScan,
                minHeight: height,
                minWidth: 48,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 7,
                  children: [
                    const Icon(AppIcons.barcode, size: 20),
                    if (hasLabel)
                      const Text('Scanner', style: AppTypography.label),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
