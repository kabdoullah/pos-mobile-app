import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';

/// Liste à plat, pleine largeur : un filet sous chaque ligne, en retrait des
/// bords de l'écran. Ni carte ni contour.
class FlatList extends StatelessWidget {
  /// Crée la liste.
  const FlatList({required this.children, super.key});

  /// Lignes de la liste.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final child in children) ...[
        child,
        const Divider(
          height: 1,
          indent: AppSpacing.md,
          endIndent: AppSpacing.md,
        ),
      ],
    ],
  );
}
