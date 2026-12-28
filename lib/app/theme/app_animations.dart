import 'package:flutter/material.dart';

/// Courbes et durées d'animation pour POS Mobile CI.
///
/// Mouvement standardisé pour un rendu fluide et soigné. Toutes les animations
/// utilisent les courbes Material 3 (easeIn, easeOut, easeInOut) avec des
/// durées réglées d'un retour rapide (short : 150 ms) à une attente modérée
/// (long : 600 ms).
class AppAnimations {
  /// Empêche l'instanciation
  AppAnimations._();

  // Jetons de durée
  /// Retour très rapide (ripple de bouton, bascule). 150 ms.
  static const Duration quick = Duration(milliseconds: 150);

  /// Transition standard (glissement de page, fondu). 300 ms.
  static const Duration standard = Duration(milliseconds: 300);

  /// Animation modérée (bottom sheet, modale). 400 ms.
  static const Duration moderate = Duration(milliseconds: 400);

  /// Lente pour l'emphase (spinner de chargement, cascade de liste). 600 ms.
  static const Duration slow = Duration(milliseconds: 600);

  // Refonte « Les touches »
  /// Appui sur une touche. 80 ms.
  static const Duration press = Duration(milliseconds: 80);

  /// Ajout d'un produit au panier. 220 ms.
  static const Duration addToCart = Duration(milliseconds: 220);

  /// Refus : stock dépassé. 200 ms.
  static const Duration warn = Duration(milliseconds: 200);

  /// Ouverture d'une feuille. 240 ms.
  static const Duration sheet = Duration(milliseconds: 240);

  /// Changement d'onglet. 240 ms.
  static const Duration tab = Duration(milliseconds: 240);

  /// Passage de la grille à la liste. 180 ms.
  static const Duration viewSwitch = Duration(milliseconds: 180);

  /// Vente validée. 320 ms, avec [successCurve].
  static const Duration success = Duration(milliseconds: 320);

  /// Respiration d'un chargement. 1,1 s.
  static const Duration breathing = Duration(milliseconds: 1100);

  /// Courbe de la vente validée.
  static const Curve successCurve = Curves.easeOutBack;

  // Jetons de courbe (Material 3)
  /// Courbe de décélération. Pour les animations d'entrée/apparition.
  static const Curve easeOut = Curves.easeOutCubic;

  /// Courbe d'accélération. Pour les animations de sortie/disparition.
  static const Curve easeIn = Curves.easeInCubic;

  /// Courbe symétrique. Pour les animations bidirectionnelles (bascule, focus).
  static const Curve easeInOut = Curves.easeInOutCubic;

  /// Courbe rebondissante pour un retour ludique (rare, optionnel).
  static const Curve bounce = Curves.elasticOut;
}

/// Durées qui respectent le réglage « Réduire les animations » du téléphone.
abstract final class AppMotion {
  /// [duration], ou zéro si le système demande de réduire les animations :
  /// l'état final s'affiche alors directement.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
