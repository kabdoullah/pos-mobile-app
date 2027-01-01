import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../responsive/keyboard_builder.dart';
import '../responsive/responsive.dart';
import '../widgets/app_navigation.dart';
import '../widgets/index.dart';
import 'main_shell.dart';

/// Page ouverte par-dessus un onglet : un titre avec retour, un contenu en une
/// colonne et, au besoin, une action fixée en bas. Sur tablette, la navigation
/// reste affichée à côté.
///
/// La même page se pose à côté d'une liste avec [isPanel] : titre sans retour,
/// sans navigation autour.
class ShellPage extends StatelessWidget {
  /// Crée la page.
  const ShellPage({
    required this.branch,
    required this.title,
    required this.body,
    this.backLabel,
    this.actions = const [],
    this.bottom,
    this.isPanel = false,
    this.confirmLeave,
    super.key,
  });

  /// Onglet d'où vient la page.
  final ShellBranch branch;

  /// Titre.
  final String title;

  /// Contenu.
  final Widget body;

  /// Écran d'où l'on vient, dit sur iPhone ; `null` = chevron seul.
  final String? backLabel;

  /// Actions à droite du titre.
  final List<Widget> actions;

  /// Bouton fixé en bas.
  final Widget? bottom;

  /// Affichée à côté d'une liste, pas en plein écran.
  final bool isPanel;

  /// Voir [ShellFrame.confirmLeave].
  final Future<bool> Function()? confirmLeave;

  @override
  Widget build(BuildContext context) {
    if (isPanel) return _panel(context);
    return ShellFrame(
      branch: branch,
      confirmLeave: confirmLeave,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide =
              constraints.maxWidth >= ResponsiveBreakpoints.medium &&
              !isShortWindow(context);
          return _TapToCloseKeyboard(
            child: Scaffold(
              appBar: isWide
                  ? null
                  : PageAppBar(
                      title: title,
                      backLabel: backLabel,
                      actions: actions,
                    ),
              body: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isWide)
                      PanelHeader(
                        title: title,
                        leading: const PanelBackKey(),
                        actions: actions,
                      ),
                    Expanded(child: ContentWidth(child: body)),
                    if (bottom case final bottom?)
                      _HiddenWhileTyping(
                        child: BottomActionBar(
                          child: ContentWidth.bottom(child: bottom),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final isShort = isShortWindow(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: title, isCompact: isShort, actions: actions),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              // Colonne de 520 de la maquette, marges comprises.
              constraints: const BoxConstraints(maxWidth: 560),
              child: body,
            ),
          ),
        ),
        if (bottom case final bottom?)
          BottomActionBar(
            margin: isShort ? AppSpacing.md : AppSpacing.s20,
            child: bottom,
          ),
      ],
    );
  }

  /// Marge du contenu à gauche et à droite : 20 dans un panneau de tablette,
  /// 16 ailleurs.
  static double marginOf(BuildContext context, {required bool isPanel}) =>
      isPanel && !isShortWindow(context) ? AppSpacing.s20 : AppSpacing.md;
}

/// Téléphone couché, clavier ouvert : il ne reste qu'une bande d'écran, laissée
/// au champ. Le bouton revient avec la fermeture du clavier.
class _HiddenWhileTyping extends StatelessWidget {
  const _HiddenWhileTyping({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => KeyboardBuilder(
    builder: (context, isOpen) =>
        isOpen && isShortWindow(context) ? const SizedBox.shrink() : child,
  );
}

/// Téléphone couché : un appui hors des champs ferme le clavier. Sur iPhone, le
/// clavier numérique n'a pas de touche pour le faire.
class _TapToCloseKeyboard extends StatelessWidget {
  const _TapToCloseKeyboard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true,
    onTap: isShortWindow(context)
        ? () => FocusManager.instance.primaryFocus?.unfocus()
        : null,
    child: child,
  );
}
