import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';

/// Hauteur de la zone caméra du scanner de vente.
const double saleScannerPanelHeight = 300;

/// Zone caméra du scanner de vente : l'image, un cadre de visée et la consigne
/// en bas.
///
/// Le [MobileScanner] n'est monté que si [isActive] : le démonter libère la
/// caméra (feuille ouverte, page recouverte).
class SaleScannerPanel extends StatelessWidget {
  /// Crée la zone caméra.
  const SaleScannerPanel({
    required this.controller,
    required this.isActive,
    required this.isCheckingPermission,
    required this.onDetect,
    super.key,
  });

  /// Contrôleur de la caméra, possédé par la page.
  final MobileScannerController controller;

  /// La caméra doit tourner (sinon fond sombre en pause).
  final bool isActive;

  /// Demande de permission en cours.
  final bool isCheckingPermission;

  /// Appelé à chaque détection de code-barres.
  final void Function(BarcodeCapture) onDetect;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusBanner),
      child: ColoredBox(
        color: AppColors.cameraBackground,
        child: isCheckingPermission
            ? const Center(child: AppLoadingIndicator())
            : Stack(
                fit: StackFit.expand,
                children: [
                  if (isActive)
                    MobileScanner(controller: controller, onDetect: onDetect),
                  const CustomPaint(painter: _ViewfinderPainter()),
                  Positioned(
                    left: AppSpacing.md,
                    right: AppSpacing.md,
                    bottom: AppSpacing.md,
                    child: Text(
                      'Placez le code-barres dans le cadre',
                      textAlign: TextAlign.center,
                      style: AppTypography.weight(
                        AppTypography.bodyStrong,
                        600,
                      ).copyWith(color: AppColors.onCamera),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Voile sombre percé d'un cadre de visée horizontal (forme d'un code EAN),
/// bordé de la couleur de marque.
class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero).translate(0, -AppSpacing.sm),
      width: (size.width - AppSpacing.xxl).clamp(0, 270),
      height: (size.height - 2 * AppSpacing.xxl - AppSpacing.xl).clamp(0, 150),
    );
    final hole = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(AppSpacing.radiusBanner),
    );

    canvas
      ..drawPath(
        Path()
          ..addRect(Offset.zero & size)
          ..addRRect(hole)
          ..fillType = PathFillType.evenOdd,
        Paint()..color = AppColors.cameraScrim,
      )
      ..drawRRect(
        hole,
        Paint()
          ..color = AppColors.dark.selectedBorder
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
