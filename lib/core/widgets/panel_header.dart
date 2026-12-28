import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// En-tête d'un panneau posé à côté d'une liste : titre et actions, sans
/// retour.
class PanelHeader extends StatelessWidget {
  /// Crée l'en-tête.
  const PanelHeader({
    required this.title,
    this.actions = const [],
    this.isCompact = false,
    super.key,
  });

  /// Titre.
  final String title;

  /// Actions à droite.
  final List<Widget> actions;

  /// Téléphone en paysage : 60 de haut au lieu de 84.
  final bool isCompact;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: Padding(
      padding: isCompact
          ? const EdgeInsets.fromLTRB(AppSpacing.md, 10, AppSpacing.md, 0)
          : const EdgeInsets.fromLTRB(
              AppSpacing.s20,
              AppSpacing.s20,
              AppSpacing.s20,
              0,
            ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: isCompact ? 50 : 64),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.weight(
                    isCompact
                        ? AppTypography.screenTitle
                        : AppTypography.dialogTitle,
                    850,
                  ).copyWith(color: AppColors.of(context).textPrimary),
                ),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    ),
  );
}
