import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../features/auth/providers/store_provider.dart';
import '../icons/app_icons.dart';
import '../responsive/responsive.dart';
import '../widgets/app_navigation.dart';
import '../widgets/native_tab_bar.dart';
import 'app_router.dart';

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

/// Forme de la navigation, selon la place disponible.
enum NavigationLayout {
  /// Vraie barre d'onglets d'iOS.
  nativeBar,

  /// Barre d'onglets du bas.
  bar,

  /// Rail à gauche.
  rail,

  /// Menu latéral avec libellés.
  sidebar,
}

/// Barre d'iOS sur iPhone. À `false`, l'iPhone reprend la barre dessinée par
/// Flutter, sans autre changement.
const bool useNativeTabBar = true;

/// Forme de la navigation pour une fenêtre de taille [window].
///
/// La place compte, pas l'appareil : un iPad en écran partagé étroit reçoit la
/// barre d'un iPhone. L'iPhone la garde en paysage, où iOS la fait flotter.
NavigationLayout navigationLayoutFor(Size window, TargetPlatform platform) {
  if (useNativeTabBar &&
      platform == TargetPlatform.iOS &&
      window.shortestSide < ResponsiveBreakpoints.medium) {
    return NavigationLayout.nativeBar;
  }
  return switch (window.width) {
    < ResponsiveBreakpoints.medium => NavigationLayout.bar,
    < ResponsiveBreakpoints.wide => NavigationLayout.rail,
    _ => NavigationLayout.sidebar,
  };
}

/// Coquille principale : les cinq onglets et leur navigation, pilotés par
/// [StatefulNavigationShell].
///
/// Chaque onglet correspond à une branche de la [StatefulShellRoute] déclarée
/// dans `app_router.dart` — l'état de navigation (index actif, pile de chaque
/// branche) est géré nativement par go_router, plus besoin de provider dédié.
/// La page garde sa place dans l'arbre quand la navigation change de forme :
/// une rotation ne perd ni l'onglet, ni la saisie, ni le défilement.
class MainShell extends StatelessWidget {
  /// Crée la coquille principale à partir de la shell de navigation active.
  const MainShell({required this.navigationShell, super.key});

  /// Shell fournie par [StatefulShellRoute.indexedStack], expose l'index
  /// courant et le changement de branche.
  final StatefulNavigationShell navigationShell;

  // `initialLocation: true` quand on retape l'onglet déjà actif : réinitialise
  // la branche à sa route de départ.
  void _select(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final layout = navigationLayoutFor(
      MediaQuery.sizeOf(context),
      defaultTargetPlatform,
    );
    final selectedIndex = navigationShell.currentIndex;
    return Scaffold(
      // La page passe sous la barre d'iOS, translucide.
      extendBody: layout == NavigationLayout.nativeBar,
      bottomNavigationBar: switch (layout) {
        NavigationLayout.nativeBar => NativeTabBar(
          destinations: _destinations,
          selectedIndex: selectedIndex,
          onSelected: _select,
        ),
        NavigationLayout.bar => AppTabBar(
          destinations: _destinations,
          selectedIndex: selectedIndex,
          onSelected: _select,
        ),
        NavigationLayout.rail || NavigationLayout.sidebar => null,
      },
      body: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Toujours un élément à gauche, même vide : la page reste le
            // deuxième enfant et garde son état.
            switch (layout) {
              NavigationLayout.rail => AppRail(
                destinations: _destinations,
                selectedIndex: selectedIndex,
                onSelected: _select,
              ),
              NavigationLayout.sidebar => _StoreSidebar(
                selectedIndex: selectedIndex,
                onSelected: _select,
              ),
              _ => const SizedBox.shrink(),
            },
            Expanded(
              child: _PageInsets(
                child: ActiveShellBranch(
                  branch: ShellBranch.values[selectedIndex],
                  child: navigationShell,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Page ouverte par-dessus les onglets qui garde leur navigation à gauche, sur
/// tablette. Sur téléphone, dans les deux sens, la page occupe tout l'écran.
///
/// La page garde sa place dans l'arbre quand la fenêtre change de taille :
/// une rotation ne perd pas la saisie.
class ShellFrame extends ConsumerWidget {
  /// Crée le cadre autour de [child].
  const ShellFrame({
    required this.branch,
    required this.child,
    this.confirmLeave,
    super.key,
  });

  /// Onglet d'où vient la page.
  final ShellBranch branch;

  /// Page affichée.
  final Widget child;

  /// Demande avant de quitter la page par un onglet ; `false` = rester.
  final Future<bool> Function()? confirmLeave;

  static const _routes = [
    Routes.home,
    Routes.newSale,
    Routes.inventory,
    Routes.salesHistory,
    Routes.settings,
  ];

  Future<void> _select(BuildContext context, int index) async {
    final confirmed = await (confirmLeave?.call() ?? Future.value(true));
    if (confirmed && context.mounted) context.go(_routes[index]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final window = MediaQuery.sizeOf(context);
    final isShort =
        window.height - MediaQuery.viewPaddingOf(context).vertical <
        AppRail.compactHeight;
    final layout = isShort
        ? NavigationLayout.bar
        : navigationLayoutFor(window, defaultTargetPlatform);
    void select(int index) => unawaited(_select(context, index));
    return ColoredBox(
      color: AppColors.of(context).canvas,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            switch (layout) {
              NavigationLayout.rail => AppRail(
                destinations: _destinations,
                selectedIndex: branch.index,
                onSelected: select,
              ),
              NavigationLayout.sidebar => _StoreSidebar(
                selectedIndex: branch.index,
                onSelected: select,
              ),
              _ => const SizedBox.shrink(),
            },
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Menu latéral, avec le nom de la boutique.
class _StoreSidebar extends ConsumerWidget {
  const _StoreSidebar({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(
      storeConfigProvider.select((store) => store.value?.name),
    );
    return AppSidebar(
      storeName: name == null || name.isEmpty ? 'Ma Caisse' : name,
      destinations: _destinations,
      selectedIndex: selectedIndex,
      onSelected: onSelected,
    );
  }
}

/// Fait connaître aux pages la hauteur de la barre sous laquelle elles
/// passent : `Scaffold` ne l'annonce que dans `padding`, alors qu'un bouton
/// flottant se place d'après `viewPadding`.
class _PageInsets extends StatelessWidget {
  const _PageInsets({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        viewPadding: media.viewPadding.copyWith(
          bottom: math.max(media.viewPadding.bottom, media.padding.bottom),
        ),
      ),
      child: child,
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
const _destinations = <NavigationDestinationData>[
  NavigationDestinationData(
    label: 'Accueil',
    icon: AppIcons.storefront,
    selectedIcon: AppIcons.storefrontFill,
  ),
  NavigationDestinationData(
    label: 'Vendre',
    icon: AppIcons.cashRegister,
    selectedIcon: AppIcons.cashRegisterFill,
  ),
  NavigationDestinationData(
    label: 'Stock',
    icon: AppIcons.package,
    selectedIcon: AppIcons.packageFill,
  ),
  NavigationDestinationData(
    label: 'Historique',
    icon: AppIcons.receipt,
    selectedIcon: AppIcons.receiptFill,
  ),
  NavigationDestinationData(
    label: 'Paramètres',
    icon: AppIcons.gearSix,
    selectedIcon: AppIcons.gearSixFill,
  ),
];
