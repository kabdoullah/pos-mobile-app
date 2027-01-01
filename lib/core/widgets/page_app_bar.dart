import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';

/// En-tête d'une page avec retour.
///
/// Android : flèche, titre à gauche. iPhone : chevron, avec le nom de l'écran
/// d'où l'on vient ([backLabel]) s'il tient en entier à côté du titre centré.
class PageAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Crée l'en-tête.
  const PageAppBar({
    required this.title,
    this.backLabel,
    this.actions = const [],
    super.key,
  });

  /// Titre.
  final String title;

  /// Écran d'où l'on vient, sur iPhone ; `null` = chevron seul.
  final String? backLabel;

  /// Actions à droite.
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  static double _textWidth(
    BuildContext context,
    String text,
    TextStyle? style,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: _maxScale),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// Largeur du chevron et de [label] ; `null` s'il serait coupé, ou s'il
  /// ferait rétrécir le titre : chevron seul, comme sur iPhone.
  double? _backWidth(BuildContext context, String? label) {
    if (label == null) return null;
    final labelWidth = _textWidth(
      context,
      label,
      Theme.of(context).textButtonTheme.style?.textStyle?.resolve({}),
    );
    final width = _backStart + _caretSize + _caretGap + labelWidth.ceil() + 1;
    final side =
        (MediaQuery.sizeOf(context).width -
            _textWidth(context, title, AppTypography.price)) /
        2;
    return width + AppSpacing.sm <= side ? width : null;
  }

  static const _maxScale = 1.2;
  static const _backStart = 10.0;
  static const _caretSize = 20.0;
  static const _caretGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final isApple = Theme.of(context).platform == TargetPlatform.iOS;
    final backLabel = this.backLabel;
    final backWidth = isApple ? _backWidth(context, backLabel) : null;
    void back() => Navigator.of(context).maybePop();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: isApple,
        titleSpacing: isApple ? AppSpacing.sm : 0,
        titleTextStyle: isApple
            ? AppTypography.price.copyWith(
                color: Theme.of(context).appBarTheme.foregroundColor,
              )
            : null,
        leadingWidth: backWidth,
        leading: backWidth != null && backLabel != null
            ? TextButton(
                onPressed: back,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.only(left: _backStart),
                  alignment: Alignment.centerLeft,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: _caretGap,
                  children: [
                    const Icon(AppIcons.caretLeft, size: _caretSize),
                    Flexible(
                      child: Text(
                        backLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        semanticsLabel: 'Retour, $backLabel',
                      ),
                    ),
                  ],
                ),
              )
            : IconButton(
                tooltip: 'Retour',
                onPressed: back,
                icon: Icon(isApple ? AppIcons.caretLeft : AppIcons.arrowLeft),
              ),
        // Trop long : il rétrécit au lieu d'être coupé.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
        actions: [
          ...actions,
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );
  }
}
