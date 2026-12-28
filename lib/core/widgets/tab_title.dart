import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../responsive/responsive.dart';

/// Titre d'un onglet : 28 sur Android, 31 sur iPhone, 26 sur tablette.
///
/// Il grandit moins que le reste : les touches à droite gardent leur place.
class TabTitle extends StatelessWidget {
  /// Crée le titre.
  const TabTitle(this.text, {this.style, super.key});

  /// Texte.
  final String text;

  /// Style imposé ; `null` = celui d'un titre d'onglet.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final style =
        this.style ??
        (MediaQuery.sizeOf(context).shortestSide >= ResponsiveBreakpoints.medium
            ? AppTypography.tabTitleWide
            : Theme.of(context).platform == TargetPlatform.iOS
            ? AppTypography.tabTitleIos
            : AppTypography.tabTitle);
    return Semantics(
      header: true,
      child: Text(
        text,
        maxLines: 1,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
        style: style.copyWith(color: AppColors.of(context).textPrimary),
      ),
    );
  }
}
