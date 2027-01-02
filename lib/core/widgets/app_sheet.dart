import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';

/// Clé de la poignée d'une feuille, pour les tests.
@visibleForTesting
const appSheetHandleKey = Key('app-sheet-handle');

const double _floatingMargin = AppSpacing.sm;

/// Ouvre une feuille du bas : le seul point d'entrée de l'app.
///
/// Android : collée au bord inférieur. iPhone : flottante, à 8 des bords. Dans
/// les deux cas, le voile couvre aussi la barre d'onglets.
///
/// Un choix obligatoire passe [isDismissible] et [enableDrag] à `false` : la
/// poignée disparaît, puisqu'elle ne servirait à rien.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  final isFloating = Theme.of(context).platform == TargetPlatform.iOS;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    clipBehavior: Clip.antiAlias,
    shape: isFloating
        ? _FloatingSheetBorder(
            side: BorderSide(color: AppColors.of(context).border),
          )
        : null,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: AppAnimations.sheet,
            reverseDuration: AppAnimations.viewSwitch,
          ),
    builder: (context) => _SheetBody(
      isFloating: isFloating,
      hasHandle: enableDrag,
      child: Builder(builder: builder),
    ),
  );
}

/// En-tête d'une feuille : titre et bouton « Fermer ».
class AppSheetHeader extends StatelessWidget {
  /// Crée l'en-tête ; [onClose] nul = fermeture impossible pour l'instant.
  const AppSheetHeader({required this.title, required this.onClose, super.key});

  /// Titre de la feuille.
  final String title;

  /// Ferme la feuille.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.dialogTitle.copyWith(
              color: AppColors.of(context).textPrimary,
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: 'Fermer',
        onPressed: onClose,
        icon: const Icon(AppIcons.x),
      ),
    ],
  );
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.isFloating,
    required this.hasHandle,
    required this.child,
  });

  final bool isFloating;
  final bool hasHandle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasHandle)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: DecoratedBox(
              key: appSheetHandleKey,
              decoration: BoxDecoration(
                color: AppColors.of(context).keyBorder,
                borderRadius: BorderRadius.circular(3),
              ),
              child: const SizedBox(width: 40, height: 5),
            ),
          ),
        Flexible(child: child),
      ],
    );
    if (!isFloating) return body;

    // La marge flottante fait déjà partie de la zone du système et de la
    // hauteur du clavier : le contenu ne la compte pas une seconde fois.
    final media = MediaQuery.of(context);
    EdgeInsets lifted(EdgeInsets insets) =>
        insets.copyWith(bottom: math.max(0, insets.bottom - _floatingMargin));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _floatingMargin,
        0,
        _floatingMargin,
        _floatingMargin,
      ),
      child: MediaQuery(
        data: media.copyWith(
          padding: lifted(media.padding),
          viewInsets: lifted(media.viewInsets),
        ),
        child: body,
      ),
    );
  }
}

/// Contour d'une feuille flottante : dessiné à 8 des bords gauche, droit et
/// bas de la feuille de Material, qui occupe toute la largeur.
class _FloatingSheetBorder extends ShapeBorder {
  const _FloatingSheetBorder({required this.side});

  final BorderSide side;

  RoundedRectangleBorder get _shape => RoundedRectangleBorder(
    side: side,
    borderRadius: BorderRadius.circular(AppSpacing.radiusSheetIos),
  );

  Rect _lift(Rect rect) => Rect.fromLTRB(
    rect.left + _floatingMargin,
    rect.top,
    rect.right - _floatingMargin,
    rect.bottom - _floatingMargin,
  );

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _shape.getInnerPath(_lift(rect), textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _shape.getOuterPath(_lift(rect), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      _shape.paint(canvas, _lift(rect), textDirection: textDirection);

  @override
  ShapeBorder scale(double t) => _FloatingSheetBorder(side: side.scale(t));
}
