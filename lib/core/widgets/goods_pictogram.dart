import 'package:flutter/material.dart';

/// Marchandise dessinée par [GoodsPictogram].
enum Goods {
  /// Sac de farine ou de riz.
  sack,

  /// Bouteille d'huile.
  bottle,

  /// Savon.
  soap,
}

/// Pictogramme d'une marchandise, dessiné : net à toutes les tailles, sans
/// fichier image. Décoratif : muet pour les lecteurs d'écran.
class GoodsPictogram extends StatelessWidget {
  /// Dessine [goods] dans un carré de [size] points.
  const GoodsPictogram(this.goods, {this.size = 64, super.key});

  /// Marchandise.
  final Goods goods;

  /// Côté du dessin.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _GoodsPainter(goods)),
  );
}

/// Dessins des maquettes, sur une grille de 64. Leurs couleurs sont celles de
/// l'emballage : les mêmes en clair et en sombre.
class _GoodsPainter extends CustomPainter {
  const _GoodsPainter(this.goods);

  final Goods goods;

  static const _dark = Color(0xFF78350F);
  static const _cocoa = Color(0xFF9A5527);
  static const _amber = Color(0xFFE3A979);
  static const _pink = Color(0xFFE7B49A);
  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    void fill(Path path, Color color) =>
        canvas.drawPath(path, Paint()..color = color);
    void line(Path path, Color color, double width) => canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
    Path rect(double x, double y, double w, double h, [double r = 0]) => Path()
      ..addRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      );

    switch (goods) {
      case Goods.sack:
        fill(
          Path()..addPolygon(const [
            Offset(19, 5),
            Offset(45, 5),
            Offset(41, 15),
            Offset(23, 15),
          ], true),
          _dark,
        );
        fill(
          Path()
            ..moveTo(18, 15)
            ..relativeLineTo(28, 0)
            ..relativeCubicTo(5, 10, 8, 26, 6, 42)
            ..relativeCubicTo(-7, 5, -33, 5, -40, 0)
            ..relativeCubicTo(-2, -16, 1, -32, 6, -42)
            ..close(),
          _white,
        );
        fill(rect(20, 28, 24, 22), _cocoa);
        final ear = Path()
          ..moveTo(32, 47)
          ..lineTo(32, 34);
        for (final y in const [38.0, 44.0]) {
          ear
            ..moveTo(27, y - 4)
            ..lineTo(32, y)
            ..lineTo(37, y - 4);
        }
        line(ear, _amber, 2.5);
      case Goods.bottle:
        fill(rect(25, 3, 14, 8), _dark);
        fill(
          Path()
            ..moveTo(26, 11)
            ..lineTo(38, 11)
            ..lineTo(38, 16)
            ..lineTo(45, 25)
            ..lineTo(45, 56)
            ..arcToPoint(const Offset(40, 61), radius: const Radius.circular(5))
            ..lineTo(24, 61)
            ..arcToPoint(const Offset(19, 56), radius: const Radius.circular(5))
            ..lineTo(19, 25)
            ..lineTo(26, 16)
            ..close(),
          _amber,
        );
        fill(rect(19, 32, 26, 18), _white);
        fill(
          Path()
            ..moveTo(32, 35)
            ..relativeCubicTo(4, 5, 5, 6.5, 5, 8.5)
            ..arcToPoint(
              const Offset(27, 43.5),
              radius: const Radius.circular(5),
            )
            ..relativeCubicTo(0, -2, 1, -3.5, 5, -8.5)
            ..close(),
          _cocoa,
        );
      case Goods.soap:
        fill(rect(7, 27, 50, 28, 8), _pink);
        fill(rect(14, 33, 36, 16, 5), _white);
        canvas
          ..drawCircle(const Offset(46, 17), 6, Paint()..color = _white)
          ..drawCircle(const Offset(33, 12), 4, Paint()..color = _white);
        line(
          Path()
            ..moveTo(24, 41)
            ..lineTo(40, 41),
          _cocoa,
          3,
        );
    }
  }

  @override
  bool shouldRepaint(_GoodsPainter oldDelegate) => oldDelegate.goods != goods;
}
