import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Pictogramme « colis » : produit sans photo. Dessiné, sans police d'icônes
/// (grille 24 × 24, trait 1,75, extrémités arrondies).
class PackageIcon extends StatelessWidget {
  /// Crée le pictogramme de [size] points.
  const PackageIcon({this.size = 24, super.key});

  /// Côté du pictogramme.
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _PackagePainter(AppColors.of(context).textSecondary),
  );
}

class _PackagePainter extends CustomPainter {
  const _PackagePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        // M12 3l8 4.5v9L12 21l-8-4.5v-9z M4 7.5l8 4.5 8-4.5 M12 12v9
        Path()
          ..moveTo(12, 3)
          ..lineTo(20, 7.5)
          ..lineTo(20, 16.5)
          ..lineTo(12, 21)
          ..lineTo(4, 16.5)
          ..lineTo(4, 7.5)
          ..close()
          ..moveTo(4, 7.5)
          ..lineTo(12, 12)
          ..lineTo(20, 7.5)
          ..moveTo(12, 12)
          ..lineTo(12, 21),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.75
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_PackagePainter oldDelegate) => color != oldDelegate.color;
}
