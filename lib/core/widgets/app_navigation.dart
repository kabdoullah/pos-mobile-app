import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Un onglet de la navigation principale.
@immutable
class NavigationDestinationData {
  /// Crée un onglet.
  const NavigationDestinationData({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  /// Nom affiché, toujours visible.
  final String label;

  /// Icône au trait.
  final IconData icon;

  /// Icône pleine de l'onglet ouvert.
  final IconData selectedIcon;
}

/// Barre d'onglets du bas (téléphone Android, fenêtre étroite).
class AppTabBar extends StatelessWidget {
  /// Crée la barre.
  const AppTabBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Onglets, dans l'ordre.
  final List<NavigationDestinationData> destinations;

  /// Onglet ouvert.
  final int selectedIndex;

  /// Appui sur un onglet, y compris celui déjà ouvert.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        // La maquette laisse 10 sous les onglets ; la marge du système suffit
        // quand elle est plus grande.
        minimum: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, destination) in destinations.indexed)
                Expanded(
                  child: NavigationItem(
                    destination: destination,
                    selected: index == selectedIndex,
                    onTap: () => onSelected(index),
                    minHeight: 64,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rail à gauche (tablette, téléphone Android en paysage).
class AppRail extends StatelessWidget {
  /// Crée le rail.
  const AppRail({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Sous cette hauteur (téléphone en paysage), le logo laisse sa place aux
  /// onglets.
  static const double compactHeight = 480;

  /// Onglets, dans l'ordre.
  final List<NavigationDestinationData> destinations;

  /// Onglet ouvert.
  final int selectedIndex;

  /// Appui sur un onglet, y compris celui déjà ouvert.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    // Hauteur de la fenêtre, pas la place restante : le rail ne change pas de
    // forme quand le clavier s'ouvre.
    final height =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewPaddingOf(context).vertical;
    final compact = height < compactHeight;
    final padding = !compact
        ? 18.0
        : height < 374
        ? AppSpacing.xs
        : AppSpacing.s12;
    final itemHeight = compact
        ? ((height - 2 * padding) / destinations.length).clamp(56.0, 70.0)
        : 68.0;
    // Le reste de la hauteur, réparti entre les onglets en paysage.
    final spacing = compact
        ? math.max(
            0.0,
            (height - 2 * padding - itemHeight * destinations.length) /
                (destinations.length - 1),
          )
        : AppSpacing.sm;
    return _SidePanel(
      width: compact ? 84 : 92,
      padding: EdgeInsets.symmetric(vertical: padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: [
          if (!compact)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Center(child: _AppLogo(semanticLabel: 'Ma Caisse')),
            ),
          for (final (index, destination) in destinations.indexed)
            NavigationItem(
              destination: destination,
              selected: index == selectedIndex,
              onTap: () => onSelected(index),
              minHeight: itemHeight,
            ),
        ],
      ),
    );
  }
}

/// Menu latéral avec libellés (grande tablette).
class AppSidebar extends StatelessWidget {
  /// Crée le menu.
  const AppSidebar({
    required this.storeName,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Nom de la boutique, en tête du menu.
  final String storeName;

  /// Onglets, dans l'ordre.
  final List<NavigationDestinationData> destinations;

  /// Onglet ouvert.
  final int selectedIndex;

  /// Appui sur un onglet, y compris celui déjà ouvert.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return _SidePanel(
      width: 232,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 18),
            child: Row(
              spacing: AppSpacing.s12,
              children: [
                const _AppLogo(),
                Expanded(
                  child: Text(
                    storeName,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.navTitle.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final (index, destination) in destinations.indexed)
            NavigationItem(
              destination: destination,
              selected: index == selectedIndex,
              onTap: () => onSelected(index),
              minHeight: 52,
              horizontal: true,
            ),
        ],
      ),
    );
  }
}

/// Un onglet : icône dans sa pastille au-dessus du libellé, ou les deux sur
/// une ligne quand [horizontal].
class NavigationItem extends StatelessWidget {
  /// Crée l'onglet.
  const NavigationItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    required this.minHeight,
    this.horizontal = false,
    super.key,
  });

  /// Onglet représenté.
  final NavigationDestinationData destination;

  /// Onglet ouvert.
  final bool selected;

  /// Appui.
  final VoidCallback onTap;

  /// Hauteur minimale ; un texte agrandi peut la dépasser.
  final double minHeight;

  /// Libellé à droite de l'icône (menu latéral).
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final duration = AppMotion.of(context, AppAnimations.tab);
    final radius = BorderRadius.circular(AppSpacing.radiusKey);

    final icon = Icon(
      selected ? destination.selectedIcon : destination.icon,
      size: 25,
      color: selected ? colors.selectedBorder : colors.textSecondary,
    );
    // Le libellé rétrécit plutôt que d'être coupé.
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: horizontal ? Alignment.centerLeft : Alignment.center,
      child: Text(
        destination.label,
        maxLines: 1,
        style: AppTypography.weight(
          horizontal ? AppTypography.bodyStrong : AppTypography.navLabel,
          selected ? 800 : 600,
        ).copyWith(color: selected ? colors.textPrimary : colors.textSecondary),
      ),
    );
    final fill = selected
        ? colors.actionSubtle
        : colors.actionSubtle.withValues(alpha: 0);

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: horizontal
                ? AnimatedContainer(
                    duration: duration,
                    curve: AppAnimations.easeOut,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: radius,
                    ),
                    child: Row(
                      spacing: AppSpacing.s12,
                      children: [
                        icon,
                        Expanded(child: label),
                      ],
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xs,
                    children: [
                      AnimatedContainer(
                        duration: duration,
                        curve: AppAnimations.easeOut,
                        width: 60,
                        height: 32,
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: icon,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: label,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Panneau de gauche, sur toute la hauteur de l'écran : fond, filet à droite,
/// défilement quand le texte agrandi ne tient plus.
class _SidePanel extends StatelessWidget {
  const _SidePanel({
    required this.width,
    required this.padding,
    required this.child,
  });

  final double width;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border(right: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        left: false,
        right: false,
        child: SingleChildScrollView(
          primary: false,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Icône de l'app ; décorative sans [semanticLabel].
class _AppLogo extends StatelessWidget {
  const _AppLogo({this.semanticLabel});

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(11),
    child: Image.asset(
      'assets/images/app_icon.png',
      width: 44,
      height: 44,
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    ),
  );
}
