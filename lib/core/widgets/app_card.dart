import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Grand bloc d'état (caisse, synchronisation, montant à payer) : fond de zone
/// de repos, sans contour ni ombre. Cliquable en option.
class AppCard extends StatelessWidget {
  /// Crée un bloc.
  const AppCard({
    required this.child,
    this.onTap,
    this.padding = AppSpacing.md,
    super.key,
  });

  /// Contenu du bloc.
  final Widget child;

  /// Appelé au toucher ; `null` = bloc non cliquable.
  final VoidCallback? onTap;

  /// Marge intérieure.
  final double padding;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final borderRadius = BorderRadius.circular(AppSpacing.radiusBanner);
    return Material(
      color: colors.surfaceSunken,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        highlightColor: colors.border,
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      ),
    );
  }
}
