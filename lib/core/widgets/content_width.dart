import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';

/// Limite la largeur d'une page à une colonne : sur tablette, un formulaire ou
/// une fiche reste lisible au lieu de s'étirer.
class ContentWidth extends StatelessWidget {
  /// Crée la colonne.
  const ContentWidth({required this.child, super.key}) : _isBottom = false;

  /// Même colonne pour une barre fixée en bas, marges déjà retirées : la
  /// hauteur suit le contenu.
  const ContentWidth.bottom({required this.child, super.key})
    : _isBottom = true;

  /// Contenu de la page.
  final Widget child;

  final bool _isBottom;

  static const double _maxWidth = 640;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: _isBottom ? 1 : null,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: _isBottom ? _maxWidth - 2 * AppSpacing.md : _maxWidth,
      ),
      child: child,
    ),
  );
}
