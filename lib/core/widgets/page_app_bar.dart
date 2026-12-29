import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';

/// En-tête d'une page avec retour.
///
/// Android : flèche, titre à gauche. iPhone : chevron, avec le nom de l'écran
/// d'où l'on vient ([backLabel]), et titre centré.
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

  @override
  Widget build(BuildContext context) {
    final isApple = Theme.of(context).platform == TargetPlatform.iOS;
    final backLabel = this.backLabel;
    final scale = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.2).scale(1);
    void back() => Navigator.of(context).maybePop();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: isApple,
        titleSpacing: isApple ? AppSpacing.sm : 0,
        titleTextStyle: isApple
            ? AppTypography.price.copyWith(
                color: Theme.of(context).appBarTheme.foregroundColor,
              )
            : null,
        leadingWidth: isApple && backLabel != null ? 96 * scale : null,
        leading: isApple && backLabel != null
            ? TextButton(
                onPressed: back,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.only(left: 10),
                  alignment: Alignment.centerLeft,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    const Icon(AppIcons.caretLeft, size: 20),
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
