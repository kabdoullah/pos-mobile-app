import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

/// Tirets entre deux parties d'un reçu.
class DashedRule extends StatelessWidget {
  /// Crée les tirets.
  const DashedRule({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: CustomPaint(
      size: const Size.fromHeight(2),
      painter: _DashPainter(AppColors.of(context).keyBorder),
    ),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 10) {
      final end = x + 6 < size.width ? x + 6 : size.width;
      canvas.drawLine(Offset(x, 1), Offset(end, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}
