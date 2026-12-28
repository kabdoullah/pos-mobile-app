import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Bloc de chargement (squelette) : réserve la place du contenu à venir au
/// lieu d'un indicateur plein écran. Respiration douce, immobile si
/// le téléphone demande de réduire les animations.
class SkeletonBox extends StatefulWidget {
  /// Crée un bloc squelette de taille fixe.
  const SkeletonBox({
    this.width = double.infinity,
    required this.height,
    this.radius = AppSpacing.sm,
    super.key,
  });

  /// Largeur (par défaut : toute la largeur disponible).
  final double width;

  /// Hauteur du bloc.
  final double height;

  /// Rayon des angles.
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppAnimations.breathing,
    lowerBound: 0.45,
    upperBound: 0.85,
    value: 0.85,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0.85;
    } else if (!_controller.isAnimating) {
      unawaited(_controller.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement',
      child: FadeTransition(
        opacity: _controller,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.of(context).border,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      ),
    );
  }
}
