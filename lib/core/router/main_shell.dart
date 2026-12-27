import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../widgets/stroke_icon.dart';

/// Onglets de la [MainShell], dans l'ordre des branches de la
/// [StatefulShellRoute] (`app_router.dart`) et des destinations ci-dessous —
/// à garder synchronisés. Utiliser `ShellBranch.x.index` avec `goBranch`.
enum ShellBranch {
  /// Accueil (dashboard).
  home,

  /// Vendre (caisse).
  sale,

  /// Vue d'ensemble du stock.
  inventory,

  /// Ventes (historique).
  salesHistory,

  /// Paramètres.
  settings,
}

/// Coquille principale : Scaffold + [_AppBottomNav] pilotés par
/// [StatefulNavigationShell].
///
/// Chaque onglet correspond à une branche de la [StatefulShellRoute] déclarée
/// dans `app_router.dart` — l'état de navigation (index actif, pile de chaque
/// branche) est géré nativement par go_router, plus besoin de provider dédié.
class MainShell extends StatelessWidget {
  /// Crée la coquille principale à partir de la shell de navigation active.
  const MainShell({required this.navigationShell, super.key});

  /// Shell fournie par [StatefulShellRoute.indexedStack], expose l'index
  /// courant et le changement de branche.
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ActiveShellBranch(
        branch: ShellBranch.values[navigationShell.currentIndex],
        child: navigationShell,
      ),
      bottomNavigationBar: _AppBottomNav(
        selectedIndex: navigationShell.currentIndex,
        // `initialLocation: true` quand on retape l'onglet déjà actif :
        // réinitialise la branche à sa route de départ.
        onSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

/// Onglet affiché, pour qu'une page gardée en mémoire sache qu'on la quitte
/// (les onglets restent construits). Un écran ouvert par-dessus les onglets
/// ne le change pas.
class ActiveShellBranch extends InheritedWidget {
  /// Annonce [branch] aux pages de [child].
  const ActiveShellBranch({
    required this.branch,
    required super.child,
    super.key,
  });

  /// Onglet affiché.
  final ShellBranch branch;

  /// Onglet affiché, ou null hors de la [MainShell]. L'appelant est
  /// reconstruit à chaque changement d'onglet.
  static ShellBranch? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ActiveShellBranch>()?.branch;

  @override
  bool updateShouldNotify(ActiveShellBranch oldWidget) =>
      branch != oldWidget.branch;
}

/// Destinations, dans l'ordre de [ShellBranch].
/// Pictogrammes dessinés de la maquette : le même au trait, actif ou non
/// (seules la couleur et la graisse du libellé changent).
const _destinations = <(DesignIcon, String)>[
  (DesignIcon.home, 'Accueil'),
  (DesignIcon.sell, 'Vendre'),
  (DesignIcon.stock, 'Stock'),
  (DesignIcon.history, 'Historique'),
  (DesignIcon.settings, 'Paramètres'),
];

/// Barre de navigation v2 (remplace `NavigationBar`) : plate, 64 dp, filet
/// en haut, libellés toujours visibles ; l'onglet actif est marqué par un
/// trait `action` de 2 dp au-dessus de lui (pas d'indicateur en pilule).
class _AppBottomNav extends StatelessWidget {
  const _AppBottomNav({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final (index, (icon, label)) in _destinations.indexed)
                Expanded(
                  child: _NavItem(
                    icon: icon,
                    label: label,
                    selected: index == selectedIndex,
                    onTap: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final DesignIcon icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Onglet actif en cacao (v3) : sur la surface, le cacao 600 passe l'AA.
    final color = selected ? colors.action : colors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                StrokeIcon(icon, color: color),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.navLabel.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (selected)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: FractionallySizedBox(
                  widthFactor: 0.44,
                  child: Container(height: 2, color: colors.action),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
