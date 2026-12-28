import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../icons/app_icons.dart';

/// Barre de recherche commune (caisse, stock, ventes) : loupe, bouton
/// « Effacer » dès qu'un texte est saisi, et [actions] optionnelles à droite
/// (scan…).
class AppSearchBar extends StatelessWidget {
  /// Crée une barre de recherche.
  const AppSearchBar({
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.focusNode,
    this.keyboardType,
    this.actions = const [],
    this.height = AppSpacing.searchHeight,
    super.key,
  });

  /// Contrôleur du texte.
  final TextEditingController controller;

  /// Texte indicatif.
  final String hintText;

  /// Appelé à chaque modification (y compris `''` quand on efface).
  final ValueChanged<String> onChanged;

  /// Focus optionnel (la caisse replie la caméra pendant la saisie).
  final FocusNode? focusNode;

  /// Clavier (ex. numérique pour un n° de reçu).
  final TextInputType? keyboardType;

  /// Boutons supplémentaires après « Effacer ».
  final List<Widget> actions;

  /// Hauteur du champ.
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SearchBar(
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      hintText: hintText,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.search,
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(cs.surfaceContainerHigh),
      // Champ en creux, sans contour ni pilule.
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
        ),
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      constraints: BoxConstraints(minHeight: height),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.only(left: AppSpacing.s12, right: 6),
      ),
      leading: Icon(
        AppIcons.magnifyingGlass,
        size: 20,
        color: cs.onSurfaceVariant,
      ),
      trailing: [
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Effacer',
                  icon: const Icon(AppIcons.x),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
        ...actions,
      ],
    );
  }
}
