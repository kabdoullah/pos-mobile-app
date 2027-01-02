import 'package:flutter/material.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import 'sale_step_layout.dart';

/// En-tête de « Vente enregistrée » et de « Retour enregistré » : pastille verte
/// avec la coche, titre, puis une ligne d'explication ([status]).
class ConfirmationHeader extends StatelessWidget {
  /// Crée l'en-tête.
  const ConfirmationHeader({
    required this.layout,
    required this.announcement,
    required this.status,
    this.title = 'Vente enregistrée',
    super.key,
  });

  /// Place disponible : fixe la taille de la pastille et du titre.
  final SaleStepLayout layout;

  /// Lu par le lecteur d'écran dès l'arrivée, à la place du titre : il ajoute
  /// la monnaie à rendre.
  final String announcement;

  /// Ligne sous le titre (« Vente n° 13, espèces »).
  final Widget status;

  /// Ce qui vient d'être enregistré.
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isCompact = layout == SaleStepLayout.compact;
    // Petit téléphone : titre un peu réduit pour rester sur une ligne.
    final isNarrow =
        layout == SaleStepLayout.panel ||
        MediaQuery.sizeOf(context).width < (isCompact ? 700 : 380);
    final size = isCompact ? 56.0 : 52.0;
    // Texte agrandi : la pastille passe au-dessus et le titre grandit moins,
    // pour que « enregistrée » tienne sur une ligne.
    final isStacked = MediaQuery.textScalerOf(context).scale(1) > 1.2;
    final disc = ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.6, end: 1),
        duration: AppMotion.of(context, AppAnimations.success),
        curve: AppAnimations.successCurve,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: colors.success,
            shape: BoxShape.circle,
          ),
          child: Icon(AppIcons.check, size: 30, color: colors.canvas),
        ),
      ),
    );
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          header: true,
          liveRegion: true,
          label: announcement,
          excludeSemantics: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: Text(
              title,
              style:
                  (isNarrow ? AppTypography.stepTitle : AppTypography.tabTitle)
                      .copyWith(color: colors.textPrimary),
            ),
          ),
        ),
        status,
      ],
    );
    return isStacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s12,
            children: [disc, texts],
          )
        : Row(
            spacing: 14,
            children: [
              disc,
              Expanded(child: texts),
            ],
          );
  }
}
