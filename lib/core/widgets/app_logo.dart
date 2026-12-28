import 'package:flutter/material.dart';

/// Icône de l'app, la même que sur le Play Store. Elle a son propre fond :
/// identique en clair et en sombre.
class AppLogo extends StatelessWidget {
  /// Crée l'icône.
  const AppLogo({this.size = 44, this.semanticLabel, super.key});

  /// Côté.
  final double size;

  /// Nom lu par les lecteurs d'écran ; null = image décorative.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size / 4),
    child: Image.asset(
      'assets/images/app_icon.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    ),
  );
}
