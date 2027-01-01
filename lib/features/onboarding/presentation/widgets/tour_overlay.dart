import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../../../sales/presentation/widgets/late_tap_guard.dart';
import '../../domain/entities/tour.dart';

/// Place entre l'élément montré et le bord du cadre.
const double _holePadding = 6;

/// Épaisseur du cadre ambré.
const double _ringWidth = 3;

/// Espace entre le cadre et la bulle.
const double _gap = 18;

/// Côté du carré tourné qui dessine la pointe, et ce qui en dépasse.
const double _arrowSize = 18;
const double _arrowReach = 8;

/// Bulle la plus large, sur tablette.
const double _maxBubbleWidth = 400;

/// En dessous, une bulle posée à côté de l'élément serait illisible.
const double _minSideWidth = 260;

/// Clé de la bulle, pour les tests.
@visibleForTesting
const tourBubbleKey = Key('tour-bubble');

/// Montre [stops] un par un. Vrai si la personne est allée au bout ou a passé
/// la visite ; `null` si l'écran a disparu dessous (verrouillage).
///
/// [targetOf] donne l'élément montré, ou `null` s'il n'est plus à l'écran :
/// l'étape est alors sautée.
Future<bool?> showTour(
  BuildContext context, {
  required List<TourStop> stops,
  required BuildContext? Function(TourStop) targetOf,
}) => Navigator.of(
  context,
  rootNavigator: true,
).push(_TourRoute(stops: stops, targetOf: targetOf));

/// Élément montré, à l'écran : ce qu'on en voit, marge du cadre comprise.
/// `null` s'il n'est pas affiché.
Rect? tourHoleOf(BuildContext? target) {
  if (target == null || !target.mounted) return null;
  final box = target.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) {
    return null;
  }
  final rect = _globalRect(box);
  final seen = rect.intersect(_visibleArea(target));
  return seen.width <= 0 || seen.height <= 0
      ? null
      : seen.inflate(_holePadding);
}

Rect _globalRect(RenderBox box) =>
    MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

/// Zone où [target] peut se voir : sa liste, sans ce que la barre d'onglets ou
/// la barre du système recouvre.
Rect _visibleArea(BuildContext target) {
  final media = MediaQuery.of(target);
  final area = Rect.fromLTRB(
    0,
    0,
    media.size.width,
    media.size.height -
        math.max(media.viewPadding.bottom, media.padding.bottom),
  );
  final list = Scrollable.maybeOf(target)?.context.findRenderObject();
  return list is RenderBox && list.hasSize
      ? area.intersect(_globalRect(list))
      : area;
}

/// Fait défiler la liste si l'élément n'est pas entièrement visible ;
/// [toStart] l'amène en haut de sa liste dans tous les cas.
void _reveal(BuildContext? target, {bool toStart = false}) {
  if (target == null || !target.mounted) return;
  final box = target.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return;
  if (Scrollable.maybeOf(target) == null) return;
  final rect = _globalRect(box);
  final area = _visibleArea(target);
  final isVisible = rect.top >= area.top && rect.bottom <= area.bottom;
  if (isVisible && !toStart) return;
  unawaited(
    Scrollable.ensureVisible(
      target,
      // Trop haut pour tenir : on montre le début.
      alignment: toStart || rect.height > area.height ? 0 : 0.5,
    ),
  );
}

class _TourRoute extends PopupRoute<bool> {
  _TourRoute({required this.stops, required this.targetOf});

  final List<TourStop> stops;
  final BuildContext? Function(TourStop) targetOf;

  // Le voile est dessiné par la visite, avec son ouverture ; un appui à côté
  // ne fait rien.
  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => false;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _TourView(stops: stops, targetOf: targetOf);
}

class _TourView extends StatefulWidget {
  const _TourView({required this.stops, required this.targetOf});

  final List<TourStop> stops;
  final BuildContext? Function(TourStop) targetOf;

  @override
  State<_TourView> createState() => _TourViewState();
}

class _TourViewState extends State<_TourView> with TickerProviderStateMixin {
  /// Apparition et disparition de toute la visite. « Réduire les animations »
  /// ne raccourcit pas la sortie : elle couvre l'écart d'un double appui, dont
  /// le second toucherait l'écran dessous.
  late final _fade = AnimationController(
    vsync: this,
    duration: AppAnimations.viewSwitch,
    reverseDuration: AppAnimations.standard,
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  /// Cadre qui glisse d'un élément à l'autre.
  late final _slide = AnimationController(
    vsync: this,
    duration: AppAnimations.tourStep,
  );

  int _index = 0;
  Rect? _from;
  Rect? _hole;
  bool _isClosing = false;

  /// La liste a déjà défilé pour faire de la place à la bulle de cette étape.
  bool _hasMadeRoom = false;
  final _bubbleKey = GlobalKey();

  TourStop get _stop => widget.stops[_index];

  @override
  void initState() {
    super.initState();
    _from = _hole = tourHoleOf(widget.targetOf(_stop));
    _slide.value = 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reveal(widget.targetOf(_stop));
    });
    _watchTarget();
  }

  @override
  void dispose() {
    _fade.dispose();
    _slide.dispose();
    super.dispose();
  }

  /// L'écran continue de vivre dessous (rotation, envoi terminé, défilement) :
  /// à chaque image, le cadre suit son élément. Sans changement à l'écran, rien
  /// ne se redessine.
  void _watchTarget() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _isClosing) return;
    final hole = tourHoleOf(widget.targetOf(_stop));
    if (hole == null) {
      _advance();
    } else if (hole != _hole) {
      setState(() {
        if (!_slide.isAnimating) _from = hole;
        _hole = hole;
      });
    } else if (!_hasMadeRoom && _isCovered(hole)) {
      _hasMadeRoom = true;
      _reveal(widget.targetOf(_stop), toStart: true);
      WidgetsBinding.instance.scheduleFrame();
    }
    _watchTarget();
  });

  /// Petit écran : la bulle n'a trouvé de place ni dessus, ni dessous.
  bool _isCovered(Rect hole) {
    final box = _bubbleKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize && _globalRect(box).overlaps(hole);
  }

  /// Étape suivante encore à l'écran, ou fin de la visite.
  void _advance() {
    for (var next = _index + 1; next < widget.stops.length; next++) {
      final target = widget.targetOf(widget.stops[next]);
      final hole = tourHoleOf(target);
      if (hole == null) continue;
      setState(() {
        _from = _hole ?? hole;
        _hole = hole;
        _index = next;
        _hasMadeRoom = false;
      });
      unawaited(_slide.forward(from: 0));
      _reveal(target);
      return;
    }
    unawaited(_close());
  }

  Future<void> _close() async {
    if (_isClosing) return;
    setState(() => _isClosing = true);
    await _fade.reverse();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final hole = _hole;
    final still = MediaQuery.disableAnimationsOf(context);
    final media = MediaQuery.of(context);
    final safe = media.viewPadding + media.viewInsets;
    return PopScope(
      canPop: false,
      // Retour : comme « Passer ».
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: FadeTransition(
        opacity: still ? const AlwaysStoppedAnimation(1) : _fade,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _slide,
              builder: (context, _) => CustomPaint(
                painter: TourScrimPainter(
                  hole: still
                      ? hole
                      : Rect.lerp(
                          _from,
                          hole,
                          AppAnimations.easeOut.transform(_slide.value),
                        ),
                  isDark: Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
            if (hole != null)
              _BubblePlacement(
                hole: hole,
                insets: EdgeInsets.fromLTRB(
                  math.max(safe.left, AppSpacing.md),
                  math.max(safe.top, AppSpacing.md),
                  math.max(safe.right, AppSpacing.md),
                  math.max(safe.bottom, AppSpacing.md),
                ),
                color: AppColors.of(context).surface,
                child: AbsorbPointer(
                  key: _bubbleKey,
                  absorbing: _isClosing,
                  child: _Bubble(
                    // Une bulle neuve à chaque étape : le lecteur d'écran
                    // l'annonce et reprend en haut.
                    key: ValueKey(_stop),
                    stop: _stop,
                    number: _index + 1,
                    count: widget.stops.length,
                    onSkip: _close,
                    onNext: _advance,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Voile percé autour de l'élément, et cadre ambré.
@visibleForTesting
class TourScrimPainter extends CustomPainter {
  /// Perce le voile en [hole] ; `null` = voile plein.
  const TourScrimPainter({required this.hole, required this.isDark});

  /// Ouverture du moment, pendant le glissement aussi.
  final Rect? hole;

  /// Thème sombre : voile plus dense.
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    final scrim = Paint()
      ..color = isDark ? AppColors.tourScrimDark : AppColors.tourScrim;
    final hole = this.hole;
    if (hole == null) {
      canvas.drawRect(screen, scrim);
      return;
    }
    final shape = RRect.fromRectAndRadius(
      hole,
      const Radius.circular(AppSpacing.radiusBanner),
    );
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(screen)
          ..addRRect(shape),
        scrim,
      )
      ..drawRRect(
        shape.inflate(_ringWidth / 2),
        Paint()
          ..color = AppColors.tourRing
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ringWidth,
      );
  }

  @override
  bool shouldRepaint(TourScrimPainter oldDelegate) =>
      hole != oldDelegate.hole || isDark != oldDelegate.isDark;
}

/// Étapes, titre, phrase et touches.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.stop,
    required this.number,
    required this.count,
    required this.onSkip,
    required this.onNext,
    super.key,
  });

  final TourStop stop;
  final int number;
  final int count;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  static const double _buttonHeight = 50;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hasSteps = count > 1;
    // Un double appui sur « Suivant » ne saute pas d'étape.
    final next = LateTapGuard(
      child: PrimaryButton(
        label: !hasSteps
            ? 'J’ai compris'
            : number < count
            ? 'Suivant'
            : 'Terminer',
        height: _buttonHeight,
        onPressed: onNext,
      ),
    );
    final skip = SecondaryButton(
      label: 'Passer',
      height: _buttonHeight,
      onPressed: onSkip,
    );
    return Semantics(
      container: true,
      scopesRoute: true,
      explicitChildNodes: true,
      child: Material(
        key: tourBubbleKey,
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusBanner),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasSteps) ...[
                _Progress(number: number, count: count),
                const SizedBox(height: AppSpacing.s12),
              ],
              Semantics(
                header: true,
                namesRoute: true,
                child: Text(
                  stop.title,
                  style: AppTypography.weight(
                    AppTypography.screenTitle,
                    850,
                  ).copyWith(color: colors.textPrimary, height: 1.2),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                stop.text,
                style: AppTypography.body.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: 14),
              if (!hasSteps)
                next
              else if (context.hasLargeText) ...[
                next,
                const SizedBox(height: AppSpacing.sm),
                skip,
              ] else
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(child: skip),
                    Expanded(flex: 2, child: next),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un trait par étape, et « 1 sur 3 ».
class _Progress extends StatelessWidget {
  const _Progress({required this.number, required this.count});

  final int number;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        for (var step = 1; step <= count; step++) ...[
          if (step > 1) const SizedBox(width: 5),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: step <= number ? colors.brand : colors.border,
                borderRadius: BorderRadius.circular(3),
              ),
              child: const SizedBox(height: 5),
            ),
          ),
        ],
        const SizedBox(width: AppSpacing.s12),
        Text(
          '$number sur $count',
          semanticsLabel: 'Étape $number sur $count',
          style: AppTypography.weight(
            AppTypography.meta,
            700,
          ).copyWith(color: colors.textPrimary),
        ),
      ],
    );
  }
}

/// Pose la bulle près de [hole] et dessine sa pointe.
class _BubblePlacement extends SingleChildRenderObjectWidget {
  const _BubblePlacement({
    required this.hole,
    required this.insets,
    required this.color,
    required super.child,
  });

  final Rect hole;
  final EdgeInsets insets;
  final Color color;

  @override
  _RenderBubblePlacement createRenderObject(BuildContext context) =>
      _RenderBubblePlacement(hole, insets, color);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderBubblePlacement renderObject,
  ) => renderObject
    ..hole = hole
    ..insets = insets
    ..color = color;
}

class _RenderBubblePlacement extends RenderShiftedBox {
  _RenderBubblePlacement(this._hole, this._insets, this._color) : super(null);

  Rect _hole;
  set hole(Rect value) {
    if (value == _hole) return;
    _hole = value;
    markNeedsLayout();
  }

  EdgeInsets _insets;
  set insets(EdgeInsets value) {
    if (value == _insets) return;
    _insets = value;
    markNeedsLayout();
  }

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  /// Centre de la pointe ; `null` si la bulle a dû recouvrir l'élément.
  Offset? _arrow;

  Size _layoutChild(Rect safe, double width) {
    child!.layout(
      BoxConstraints(minWidth: width, maxWidth: width, maxHeight: safe.height),
      parentUsesSize: true,
    );
    return child!.size;
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final safe = _insets.deflateRect(Offset.zero & size);
    final width = math.min(safe.width, _maxBubbleWidth);
    final bubble = _layoutChild(safe, width);
    final below = safe.bottom - _hole.bottom - _gap;
    final above = _hole.top - _gap - safe.top;
    final prefersBelow = _hole.center.dy < size.height / 2;
    final fitsBelow = bubble.height <= below;
    final fitsAbove = bubble.height <= above;
    if (fitsBelow || fitsAbove) {
      _placeVertically(
        bubble,
        safe,
        isBelow: fitsBelow && (prefersBelow || !fitsAbove),
      );
      return;
    }

    // Élément haut (le panier d'une tablette) : la bulle se pose à côté.
    final right = safe.right - _hole.right - _gap;
    final left = _hole.left - _gap - safe.left;
    final room = math.min(math.max(left, right), _maxBubbleWidth);
    if (room >= _minSideWidth) {
      final side = _layoutChild(safe, room);
      final isRight = right >= left;
      final top = (_hole.center.dy - side.height / 2).clamp(
        safe.top,
        safe.bottom - side.height,
      );
      final dx = isRight ? _hole.right + _gap : _hole.left - _gap - side.width;
      _offset = Offset(dx, top);
      _arrow = Offset(
        isRight ? dx + _arrowInset : dx + side.width - _arrowInset,
        _clampArrow(_hole.center.dy, top, side.height),
      );
      return;
    }

    // Pas de place nulle part (texte très agrandi) : la bulle entière compte
    // plus que l'élément, qu'elle recouvre en partie.
    final full = room >= _minSideWidth ? bubble : _layoutChild(safe, width);
    _offset = Offset(
      _clampLeft(full.width, safe),
      below >= above ? safe.bottom - full.height : safe.top,
    );
    _arrow = null;
  }

  void _placeVertically(Size bubble, Rect safe, {required bool isBelow}) {
    final left = _clampLeft(bubble.width, safe);
    final top = isBelow
        ? _hole.bottom + _gap
        : _hole.top - _gap - bubble.height;
    _offset = Offset(left, top);
    _arrow = Offset(
      _clampArrow(_hole.center.dx, left, bubble.width),
      isBelow ? top + _arrowInset : top + bubble.height - _arrowInset,
    );
  }

  /// Du bord de la bulle au centre du carré de la pointe.
  static const double _arrowInset = _arrowSize * math.sqrt2 / 2 - _arrowReach;

  /// La pointe vise l'élément sans mordre sur les coins arrondis.
  static double _clampArrow(double target, double start, double extent) {
    const margin = AppSpacing.radiusBanner + _arrowSize * math.sqrt2 / 2;
    return extent < 2 * margin
        ? start + extent / 2
        : target.clamp(start + margin, start + extent - margin);
  }

  double _clampLeft(double width, Rect safe) =>
      (_hole.center.dx - width / 2).clamp(safe.left, safe.right - width);

  set _offset(Offset value) =>
      (child!.parentData! as BoxParentData).offset = value;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_arrow case final arrow?) {
      context.canvas
        ..save()
        ..translate(offset.dx + arrow.dx, offset.dy + arrow.dy)
        ..rotate(math.pi / 4)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: _arrowSize,
            height: _arrowSize,
          ),
          Paint()..color = _color,
        )
        ..restore();
    }
    super.paint(context, offset);
  }
}
