import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';

/// Lignes groupées, séparées par un filet : ni carte ni contour.
class AppListGroup extends StatelessWidget {
  /// Crée le groupe.
  const AppListGroup({
    required this.children,
    this.dividerIndent = AppSpacing.md,
    super.key,
  });

  /// Lignes, de haut en bas.
  final List<Widget> children;

  /// Retrait des filets, à gauche et à droite.
  final double dividerIndent;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final child in children) ...[
          child,
          Divider(height: 1, indent: dividerIndent, endIndent: dividerIndent),
        ],
      ],
    ),
  );
}
