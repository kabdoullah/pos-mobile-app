import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';

/// En-tête d'un panneau posé à côté d'une liste : titre et actions, sans
/// retour.
class PanelHeader extends StatelessWidget {
  /// Crée l'en-tête.
  const PanelHeader({
    required this.title,
    this.actions = const [],
    this.isCompact = false,
    this.leading,
    this.titleStyle,
    super.key,
  });

  /// Titre.
  final String title;

  /// Actions à droite.
  final List<Widget> actions;

  /// Téléphone en paysage : 60 de haut au lieu de 84.
  final bool isCompact;

  /// Touche avant le titre (revenir à l'étape précédente).
  final Widget? leading;

  /// Style du titre ; `null` = celui d'un panneau.
  final TextStyle? titleStyle;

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
            ?leading,
            Expanded(
              child: Semantics(
                header: true,
                // Trop long : il rétrécit au lieu d'être coupé.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    maxLines: 1,
                    style:
                        (titleStyle ??
                                AppTypography.weight(
                                  isCompact
                                      ? AppTypography.screenTitle
                                      : AppTypography.dialogTitle,
                                  850,
                                ))
                            .copyWith(color: AppColors.of(context).textPrimary),
                  ),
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

/// Retour d'un [PanelHeader], pour une page qui n'a pas d'autre en-tête.
class PanelBackKey extends StatelessWidget {
  /// Crée la touche.
  const PanelBackKey({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Retour',
    onPressed: () => unawaited(Navigator.of(context).maybePop()),
    icon: Icon(
      Theme.of(context).platform == TargetPlatform.iOS
          ? AppIcons.caretLeft
          : AppIcons.arrowLeft,
    ),
  );
}
