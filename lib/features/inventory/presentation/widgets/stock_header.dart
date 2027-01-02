import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';

/// En-tête de l'onglet Stock : titre, « Catégories » et le reste sous ⋮.
class StockHeader extends StatelessWidget {
  /// Crée l'en-tête.
  const StockHeader({
    required this.canEdit,
    required this.canAdjust,
    required this.isCompact,
    required this.isWide,
    required this.hasMenu,
    required this.onCreate,
    super.key,
  });

  /// L'utilisateur gère le catalogue : catégories et import.
  final bool canEdit;

  /// L'utilisateur ajuste le stock : il en voit aussi les mouvements.
  final bool canAdjust;

  /// Téléphone en paysage : touches sans libellé.
  final bool isCompact;

  /// Tablette : marges de 20.
  final bool isWide;

  /// Montre ⋮.
  final bool hasMenu;

  /// Touche + de l'en-tête (téléphone en paysage) ; `null` = pas de touche.
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: isWide
        ? const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s20, 14, 0)
        : isCompact
        ? const EdgeInsets.fromLTRB(AppSpacing.md, 10, 10, 0)
        : const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, 10, 10),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: isWide
            ? 64
            : isCompact
            ? 50
            : AppSpacing.minTapTarget,
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Petit écran ou texte agrandi : le libellé part en premier.
            final hasLabel =
                !isCompact &&
                constraints.maxWidth /
                        MediaQuery.textScalerOf(context).scale(1) >=
                    280;
            return Row(
              spacing: 6,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TabTitle(
                        'Stock',
                        style: isCompact
                            ? AppTypography.weight(
                                AppTypography.screenTitle,
                                850,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                if (canEdit)
                  _HeaderKey(
                    icon: AppIcons.tag,
                    label: 'Catégories',
                    hasLabel: hasLabel,
                    onTap: () => context.push(Routes.categories),
                  ),
                if (canEdit && onCreate != null)
                  _HeaderKey(
                    icon: AppIcons.plus,
                    label: 'Nouveau produit',
                    hasLabel: false,
                    onTap: onCreate!,
                  ),
                if (hasMenu) _menu(context),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _menu(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Plus d’options',
    icon: const Icon(AppIcons.dotsThreeVertical),
    onSelected: (route) => context.push(route),
    itemBuilder: (context) => [
      if (canAdjust)
        const PopupMenuItem(
          value: Routes.stockMovements,
          child: Text('Mouvements de stock'),
        ),
      if (canEdit)
        const PopupMenuItem(
          value: Routes.productImport,
          child: Text('Importer des produits'),
        ),
    ],
  );
}

class _HeaderKey extends StatelessWidget {
  const _HeaderKey({
    required this.icon,
    required this.label,
    required this.hasLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool hasLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: hasLabel,
    child: KeySurface(
      onTap: onTap,
      minWidth: 48,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          Icon(icon, size: 20, color: AppColors.of(context).textPrimary),
          if (hasLabel)
            Text(
              label,
              style: AppTypography.weight(
                AppTypography.meta,
                700,
              ).copyWith(color: AppColors.of(context).textPrimary),
            ),
        ],
      ),
    ),
  );
}
