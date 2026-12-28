import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// États d'une touche.
enum KeyState {
  /// Au repos.
  rest,

  /// Sous le doigt : le bord inférieur se réduit de moitié.
  pressed,

  /// Choisie : or pâle, cerclée de cacao.
  selected,

  /// Inactive : zone de repos, sans relief.
  disabled,
}

/// Relief d'une touche : une face, un bord inférieur net et un contour.
///
/// Le bord est dessiné **dans** la touche (équivalent d'une ombre intérieure
/// sans flou) : il ne change pas sa taille. Le contenu doit donc rester
/// au-dessus, avec un padding bas égal à [edge].
///
/// Interpolable : `AnimatedContainer` passe d'un état à l'autre.
@immutable
class KeyDecoration extends Decoration {
  /// Crée un relief avec des couleurs explicites.
  const KeyDecoration({
    required this.face,
    required this.edgeColor,
    required this.borderColor,
    this.edge = 4,
    this.borderWidth = 1.5,
    this.radius = AppSpacing.radiusKey,
  });

  /// Relief de la touche dans l'état [state], aux couleurs du thème courant.
  ///
  /// [primary] : touche cacao de l'action principale. [danger] : action
  /// destructive, cerclée de rouge. [edge] vaut 4, 3 pour les touches − et +,
  /// 0 pour un filtre, qui est plat.
  factory KeyDecoration.of(
    BuildContext context, {
    required KeyState state,
    bool primary = false,
    bool danger = false,
    double edge = 4,
    double radius = AppSpacing.radiusKey,
  }) {
    final c = AppColors.of(context);
    return switch (state) {
      KeyState.disabled => KeyDecoration(
        face: c.surfaceSunken,
        edgeColor: c.surfaceSunken,
        borderColor: c.surfaceSunken,
        edge: 0,
        borderWidth: 0,
        radius: radius,
      ),
      KeyState.selected => KeyDecoration(
        face: c.actionSubtle,
        edgeColor: c.selectedBorder,
        borderColor: c.selectedBorder,
        edge: edge,
        borderWidth: 2,
        radius: radius,
      ),
      KeyState.rest || KeyState.pressed => KeyDecoration(
        face: switch (state) {
          // Sans relief, seul le fond montre l'appui.
          KeyState.pressed when !primary && edge == 0 => c.surfaceSunken,
          KeyState.pressed when primary => c.actionPressed,
          _ => primary ? c.action : c.surface,
        },
        edgeColor: primary
            ? c.actionEdge
            : danger
            ? c.error
            : c.keyEdge,
        borderColor: primary
            ? c.action
            : danger
            ? c.error
            : c.keyBorder,
        edge: state == KeyState.pressed ? edge / 2 : edge,
        borderWidth: primary ? 0 : 1.5,
        radius: radius,
      ),
    };
  }

  /// Couleur de la face.
  final Color face;

  /// Couleur du bord inférieur.
  final Color edgeColor;

  /// Couleur du contour.
  final Color borderColor;

  /// Hauteur du bord inférieur ; 0 = sans relief.
  final double edge;

  /// Épaisseur du contour, dessiné vers l'intérieur ; 0 = sans contour.
  final double borderWidth;

  /// Rayon des coins.
  final double radius;

  RRect _shape(Rect rect) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      Path()..addRRect(_shape(rect));

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      _shape(Offset.zero & size).contains(position);

  @override
  KeyDecoration? lerpFrom(Decoration? a, double t) =>
      a is KeyDecoration ? _lerp(a, this, t) : null;

  @override
  KeyDecoration? lerpTo(Decoration? b, double t) =>
      b is KeyDecoration ? _lerp(this, b, t) : null;

  static KeyDecoration _lerp(KeyDecoration a, KeyDecoration b, double t) =>
      KeyDecoration(
        face: Color.lerp(a.face, b.face, t)!,
        edgeColor: Color.lerp(a.edgeColor, b.edgeColor, t)!,
        borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
        edge: lerpDouble(a.edge, b.edge, t)!,
        borderWidth: lerpDouble(a.borderWidth, b.borderWidth, t)!,
        radius: lerpDouble(a.radius, b.radius, t)!,
      );

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _KeyPainter(this);

  @override
  bool operator ==(Object other) =>
      other is KeyDecoration &&
      other.face == face &&
      other.edgeColor == edgeColor &&
      other.borderColor == borderColor &&
      other.edge == edge &&
      other.borderWidth == borderWidth &&
      other.radius == radius;

  @override
  int get hashCode =>
      Object.hash(face, edgeColor, borderColor, edge, borderWidth, radius);
}

class _KeyPainter extends BoxPainter {
  _KeyPainter(this.decoration);

  final KeyDecoration decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final d = decoration;
    final shape = d._shape(offset & configuration.size!);
    canvas.drawRRect(shape, Paint()..color = d.face);
    if (d.edge > 0) {
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRRect(shape),
          Path()..addRRect(shape.shift(Offset(0, -d.edge))),
        ),
        Paint()..color = d.edgeColor,
      );
    }
    if (d.borderWidth > 0) {
      canvas.drawDRRect(
        shape,
        shape.deflate(d.borderWidth),
        Paint()..color = d.borderColor,
      );
    }
  }
}
