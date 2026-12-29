import 'package:flutter/material.dart';

import '../responsive/responsive.dart';
import '../widgets/app_navigation.dart';
import '../widgets/index.dart';
import 'main_shell.dart';

/// Page ouverte par-dessus un onglet : un titre avec retour, un contenu en une
/// colonne et, au besoin, une action fixée en bas. Sur tablette, la navigation
/// reste affichée à côté.
class ShellPage extends StatelessWidget {
  /// Crée la page.
  const ShellPage({
    required this.branch,
    required this.title,
    required this.body,
    this.backLabel,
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

  @override
  Widget build(BuildContext context) => ShellFrame(
    branch: branch,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final isPanel =
            constraints.maxWidth >= ResponsiveBreakpoints.medium &&
            !isShortWindow(context);
        return Scaffold(
          appBar: isPanel
              ? null
              : PageAppBar(title: title, backLabel: backLabel),
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isPanel)
                  PanelHeader(title: title, leading: const PanelBackKey()),
                Expanded(child: ContentWidth(child: body)),
              ],
            ),
          ),
        );
      },
    ),
  );
}
