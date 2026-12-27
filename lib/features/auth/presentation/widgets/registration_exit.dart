import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/index.dart';

/// Retour sur une étape de l'inscription sans étape précédente : demande
/// confirmation avant de fermer l'app (le compte est déjà créé, l'étape sera
/// reproposée au prochain lancement).
///
/// Un second Retour ferme la question sans quitter.
Future<void> confirmRegistrationExit(BuildContext context) async {
  final leave = await showConfirmDialog(
    context,
    title: 'Quitter l’inscription ?',
    message: 'Votre compte est déjà créé. Vous reprendrez à cette étape.',
    confirmLabel: 'Quitter',
    cancelLabel: 'Continuer',
  );
  if (leave) await SystemNavigator.pop();
}
