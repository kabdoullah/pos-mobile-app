import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'package_icon.dart';

/// Rayon des coins, en part du côté : 8 pour 44, 10 pour 52.
const double _radiusRatio = 0.19;

/// Vignette carrée d'une image, ou [placeholder] si aucune image, pendant le
/// chargement ou en cas d'erreur.
class AppThumbnail extends StatelessWidget {
  /// Crée une vignette de [size] points.
  const AppThumbnail({
    required this.image,
    this.size = 44,
    this.placeholder,
    super.key,
  });

  /// Image affichée ; `null` = [placeholder].
  final ImageProvider? image;

  /// Dessin sans image ; par défaut, le pictogramme « colis ».
  final Widget? placeholder;

  /// Côté de la vignette.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final image = this.image;
    // Décodage à la taille affichée : pas d'image pleine résolution en mémoire.
    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final fallback = ColoredBox(
      color: colors.surfaceSunken,
      child: Center(child: placeholder ?? PackageIcon(size: size * 0.5)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * _radiusRatio),
      child: SizedBox.square(
        dimension: size,
        child: image == null
            ? fallback
            : Image(
                image: ResizeImage(image, width: cacheSize),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (_, child, frame, wasSynchronouslyLoaded) =>
                    frame == null && !wasSynchronouslyLoaded ? fallback : child,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
