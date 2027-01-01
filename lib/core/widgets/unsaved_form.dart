import 'package:flutter/widgets.dart';

import 'confirm_dialog.dart';

/// Formulaire de réglages : une saisie commencée n'est pas jetée par un retour,
/// un onglet ou une autre ligne de la liste.
mixin UnsavedForm<T extends StatefulWidget> on State<T> {
  /// Vrai si la saisie diffère de ce qui est enregistré.
  bool get hasChanges;

  /// Enregistrement en cours : quitter ferait perdre son résultat.
  bool get isSaving;

  /// Vrai si l'on peut quitter, au besoin après confirmation.
  Future<bool> confirmLeave() async {
    if (isSaving) return false;
    if (!hasChanges) return true;
    return showConfirmDialog(
      context,
      title: 'Abandonner ces changements ?',
      message: 'Ce que vous avez saisi sera perdu.',
      confirmLabel: 'Abandonner',
      cancelLabel: 'Continuer la saisie',
      isDangerous: true,
    );
  }

  /// Entoure la page ouverte en plein écran : le retour demande confirmation.
  Widget guardBack(Widget child) => PopScope(
    canPop: !hasChanges && !isSaving,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (await confirmLeave() && mounted) Navigator.of(context).pop();
    },
    child: child,
  );
}
