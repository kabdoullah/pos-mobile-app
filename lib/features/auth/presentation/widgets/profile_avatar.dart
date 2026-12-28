import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

/// Avatar d'un membre : l'initiale de son prénom dans un rond. Toujours
/// accompagné du nom : deux membres peuvent avoir la même initiale.
class ProfileAvatar extends StatelessWidget {
  /// Crée l'avatar.
  const ProfileAvatar({required this.name, required this.size, super.key});

  /// Nom du membre.
  final String name;

  /// Diamètre.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final trimmed = name.trim();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surfaceSunken,
      ),
      child: Text(
        trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase(),
        // Le rond ne grandit pas : la lettre suit sa taille, pas celle du
        // texte du téléphone.
        textScaler: TextScaler.noScaling,
        style: AppTypography.weight(
          AppTypography.label,
          800,
        ).copyWith(color: colors.selectedBorder, fontSize: size * 0.41),
      ),
    );
  }
}
