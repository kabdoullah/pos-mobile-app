import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';

/// Choix d'une passation : ce qu'on fait et ce que cela entraîne. Aucun n'est
/// mis en avant : les deux sont légitimes.
class HandoverOption extends StatelessWidget {
  /// Crée l'option.
  const HandoverOption({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    super.key,
  });

  /// Pictogramme.
  final IconData icon;

  /// Action (« Clôturer et changer d'utilisateur »).
  final String title;

  /// Conséquence, en une phrase.
  final String detail;

  /// Choix fait.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return KeySurface(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        spacing: 14,
        children: [
          IconTile(icon, size: 44),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.weight(
                    AppTypography.label,
                    700,
                  ).copyWith(color: colors.textPrimary),
                ),
                Text(
                  detail,
                  style: AppTypography.metaRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
