import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import 'sale_step_layout.dart';

/// En-tête de l'étape Encaisser : retour, titre et « Vider ».
///
/// iPhone en portrait : titre centré et « ‹ Vendre ». Panneau : titre, et
/// « ‹ Panier » à droite. Le texte y grandit moins que dans la page : les
/// commandes gardent leur place.
class CheckoutHeader extends StatelessWidget {
  /// Crée l'en-tête.
  const CheckoutHeader({
    required this.layout,
    required this.onBack,
    required this.onClear,
    super.key,
  });

  /// Place disponible.
  final SaleStepLayout layout;

  /// Retour au catalogue, ou au panier dans un panneau.
  final VoidCallback onBack;

  /// Vide le panier ; `null` quand il est déjà vide. Sans effet dans un
  /// panneau, où « Vider » est dans le panier.
  final VoidCallback? onClear;

  static const _title = 'Encaisser';

  @override
  Widget build(BuildContext context) {
    final isApple = Theme.of(context).platform == TargetPlatform.iOS;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: switch (layout) {
        SaleStepLayout.page when isApple => _applePage(context),
        SaleStepLayout.page => _page(
          context,
          icon: AppIcons.arrowLeft,
          minHeight: 56,
          gap: AppSpacing.xs,
          padding: const EdgeInsets.only(left: 6, right: AppSpacing.s12),
          titleStyle: AppTypography.screenTitle,
        ),
        SaleStepLayout.compact => _page(
          context,
          icon: isApple ? AppIcons.caretLeft : AppIcons.arrowLeft,
          minHeight: 50,
          gap: AppSpacing.sm,
          padding: const EdgeInsets.only(left: 6, top: 10, right: 6),
          titleStyle: AppTypography.weight(AppTypography.screenTitle, 850),
        ),
        SaleStepLayout.panel => _panel(context),
      },
    );
  }

  Widget _page(
    BuildContext context, {
    required IconData icon,
    required double minHeight,
    required double gap,
    required EdgeInsets padding,
    required TextStyle titleStyle,
  }) => Padding(
    padding: padding,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        children: [
          SizedBox.square(
            dimension: AppSpacing.minTapTarget,
            child: IconButton(
              tooltip: 'Retour',
              padding: EdgeInsets.zero,
              onPressed: onBack,
              icon: Icon(icon),
            ),
          ),
          SizedBox(width: gap),
          Expanded(child: _titleText(context, titleStyle)),
          ?_clearButton(),
        ],
      ),
    ),
  );

  Widget _applePage(BuildContext context) => SizedBox(
    height: 48,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: NavigationToolbar(
        leading: _backLink('Vendre', semanticsLabel: 'Retour à Vendre'),
        middle: _titleText(context, AppTypography.price),
        trailing: _clearButton(),
      ),
    ),
  );

  Widget _panel(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.s20,
      AppSpacing.s20,
      AppSpacing.s20,
      0,
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Row(
        spacing: AppSpacing.s12,
        children: [
          Expanded(
            child: _titleText(
              context,
              AppTypography.weight(AppTypography.dialogTitle, 850),
            ),
          ),
          _backLink('Panier', semanticsLabel: 'Retour au panier'),
        ],
      ),
    ),
  );

  Widget _titleText(BuildContext context, TextStyle style) => Semantics(
    header: true,
    child: Text(
      _title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style.copyWith(color: AppColors.of(context).textPrimary),
    ),
  );

  Widget _backLink(String label, {required String semanticsLabel}) =>
      TextButton(
        onPressed: onBack,
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: layout == SaleStepLayout.panel ? AppSpacing.sm : 2,
          children: [
            const Icon(AppIcons.caretLeft, size: 20),
            Flexible(
              child: Text(label, maxLines: 1, semanticsLabel: semanticsLabel),
            ),
          ],
        ),
      );

  Widget? _clearButton() => onClear == null
      ? null
      : TextButton(
          onPressed: onClear,
          child: const Text('Vider', semanticsLabel: 'Vider le panier'),
        );
}
