import 'package:flutter/widgets.dart';

/// Ferme l'écran, la feuille ou la boîte de dialogue de [context], une seule
/// fois : deux appuis avant l'animation de fermeture fermeraient aussi la page
/// du dessous.
void popOnce<T>(BuildContext context, [T? result]) {
  if (!context.mounted) return;
  if (ModalRoute.of(context)?.isCurrent ?? false) {
    Navigator.of(context).pop(result);
  }
}
