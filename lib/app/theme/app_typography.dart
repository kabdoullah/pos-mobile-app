import 'package:flutter/material.dart';

/// Système typographique de la refonte « Les touches ».
///
/// Une seule famille, Archivo (OFL), embarquée dans `assets/fonts/` pour
/// fonctionner hors ligne. C'est une police **variable** : chaque style fixe
/// sa graisse (axe `wght`) et sa largeur (axe `wdth`). Les titres et les
/// montants sont larges et gras, le texte courant garde une largeur normale.
///
/// **Ne pas surcharger `fontWeight`** : l'axe `wght` du style l'emporte et le
/// changement reste sans effet. Utiliser [weight], ou [strong] pour un mot
/// appuyé dans une phrase.
///
/// Échelle — un nom par rôle :
///
/// | Style | Taille | Graisse / largeur | Rôle |
/// |---|---|---|---|
/// | [figureDisplay] | 52 | 800 / 108 | Le montant du jour, sur l'Accueil seulement |
/// | [figureHero] | 40 | 800 / 108 | Le chiffre décisif de l'écran |
/// | [figureInput] | 26 | 750 / 108 | Saisie d'un montant en grand |
/// | [figureLarge] | 22 | 800 / 108 | Montant mis en avant, secondaire au héros |
/// | [figureSmall] | 19 | 800 / 108 | Chiffre dans une tuile ou une ligne |
/// | [entryTitle] | 30 | 850 / 112 | Titre d'un écran d'entrée : connexion, profils, inscription |
/// | [tabTitle] | 28 | 850 / 112 | Titre d'un des cinq onglets, accueil par le prénom |
/// | [stepTitle] | 25 | 850 / 110 | Titre d'un état qui occupe l'écran |
/// | [screenTitle] | 21 | 800 / 108 | Titre d'un écran avec retour |
/// | [sectionTitle] | 19 | 800 / 108 | Titre de section, de feuille ou de dialogue |
/// | [heading] | 18 | 600 / 100 | Titre d'un état vide ou d'un bloc dans la page |
/// | [groupTitle] | 19 | 800 / 108 | Titre de groupe dans une liste |
/// | [actionLabel] | 19 | 800 / 106 | Libellé de l'action principale, sur la touche cacao |
/// | [label] | 16 | 700 / 100 | Libellé de bouton et d'action secondaire |
/// | [bodyStrong] | 16 | 700 / 100 | Texte appuyé : nom de produit, valeur d'une ligne, onglet |
/// | [body] | 16 | 500 / 100 | Texte courant. Taille minimale du texte courant. |
/// | [meta] | 15 | 600 / 100 | Métadonnées : horodatage, numéro, stock, message sous un champ |
/// | [metaRegular] | 15 | 500 / 100 | Métadonnées secondaires, moins appuyées que [meta] |
/// | [caption] | 15 | 500 / 100 | Légende sous un indicateur |
/// | [navTitle] | 17 | 800 / 108 | Nom de la boutique en tête du menu latéral |
/// | [navLabel] | 12 | 600 / 100 | Libellés de la barre de navigation uniquement |
///
/// Pas de `fontSize` à la main : une taille absente de l'échelle est un jeton
/// manquant, à ajouter ici.
///
/// Les couleurs sont volontairement absentes — appliquées via
/// [ThemeData.textTheme] pour que le passage clair/sombre fonctionne
/// automatiquement. Les widgets qui ont besoin d'une couleur explicite
/// utilisent `.copyWith(color: AppColors.of(context).xxx)`.
class AppTypography {
  /// Empêche l'instanciation.
  AppTypography._();

  /// Famille déclarée dans `pubspec.yaml`. Répétée dans chaque style : les
  /// écrans utilisent souvent [AppTypography] directement, hors du thème.
  static const String fontFamily = 'Archivo';

  /// Chiffres à chasse fixe : les montants ne « bougent » pas quand ils
  /// changent et s'alignent en colonne.
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Mot appuyé dans une phrase en [body] : à poser sur un `TextSpan`.
  static const TextStyle strong = TextStyle(
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700), FontVariation('wdth', 100)],
  );

  /// [base] à la graisse [wght], largeur inchangée.
  static TextStyle weight(TextStyle base, double wght) => base.copyWith(
    fontWeight: _nearest(wght),
    fontVariations: [
      FontVariation('wght', wght),
      for (final variation in base.fontVariations ?? const <FontVariation>[])
        if (variation.axis != 'wght') variation,
    ],
  );

  /// Graisse standard la plus proche, pour les caractères empruntés à une
  /// police du système.
  static FontWeight _nearest(double wght) =>
      FontWeight.values[((wght / 100).round() - 1).clamp(0, 8)];

  // Chiffres

  /// Le montant du jour, sur l'Accueil seulement.
  static const TextStyle figureDisplay = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 52,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.1,
    letterSpacing: -1.5,
  );

  /// Le chiffre décisif de l'écran (à rendre, solde, total). Un seul par écran.
  static const TextStyle figureHero = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 40,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.1,
    letterSpacing: -1,
  );

  /// Montant d'un bandeau (« À rendre au client »).
  static const TextStyle figureBanner = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.1,
    letterSpacing: -0.4,
  );

  /// Saisie d'un montant en grand (champ `large`).
  static const TextStyle figureInput = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 750), FontVariation('wdth', 108)],
    height: 1.2,
    letterSpacing: -0.4,
  );

  /// Montant mis en avant, secondaire au héros.
  static const TextStyle figureLarge = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.2,
    letterSpacing: -0.3,
  );

  /// Quantité saisie en grand. 36/800, étirement 112.
  static const TextStyle figureQuantity = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 36,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 112)],
    height: 1.1,
    letterSpacing: -0.7,
  );

  /// Prix d'une tuile produit. 17/800.
  static const TextStyle price = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 100)],
    height: 1.22,
    letterSpacing: 0,
  );

  /// Chiffre dans une tuile ou une ligne (stock, total d'une ligne).
  static const TextStyle figureSmall = TextStyle(
    fontFamily: fontFamily,
    fontFeatures: tabularFigures,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.2,
    letterSpacing: 0,
  );

  // Titres

  /// Titre d'un écran d'entrée : connexion, choix du profil, inscription.
  static const TextStyle entryTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 850), FontVariation('wdth', 112)],
    height: 1.12,
    letterSpacing: -0.6,
  );

  /// Titre d'un des cinq onglets, accueil par le prénom.
  static const TextStyle tabTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 850), FontVariation('wdth', 112)],
    height: 1.15,
    letterSpacing: -0.56,
  );

  /// Titre d'un onglet sur iPhone. 31/850, étirement 112.
  static const TextStyle tabTitleIos = TextStyle(
    fontFamily: fontFamily,
    fontSize: 31,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 850), FontVariation('wdth', 112)],
    height: 1.15,
    letterSpacing: -0.62,
  );

  /// Titre d'un onglet à côté du rail ou du menu latéral. 26/850, étirement
  /// 112.
  static const TextStyle tabTitleWide = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 850), FontVariation('wdth', 112)],
    height: 1.15,
    letterSpacing: -0.52,
  );

  /// Titre d'un état qui occupe l'écran (boutique suspendue, liste vide).
  static const TextStyle stepTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 25,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 850), FontVariation('wdth', 110)],
    height: 1.15,
    letterSpacing: -0.4,
  );

  /// Titre d'un écran avec retour (AppBar).
  static const TextStyle screenTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 21,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.15,
    letterSpacing: -0.2,
  );

  /// Titre de section ou de feuille.
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.2,
    letterSpacing: -0.1,
  );

  /// Titre d'un dialogue.
  static const TextStyle dialogTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 106)],
    height: 1.25,
    letterSpacing: 0,
  );

  /// Titre d'un état vide ou d'un bloc dans la page.
  static const TextStyle heading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600), FontVariation('wdth', 100)],
    height: 1.2,
    letterSpacing: -0.1,
  );

  /// Titre de groupe dans une liste (« Aujourd'hui », « Paiement »).
  static const TextStyle groupTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.2,
    letterSpacing: -0.1,
  );

  // Texte

  /// Libellé de l'action principale, sur la touche cacao.
  static const TextStyle actionLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 106)],
    height: 1.2,
    letterSpacing: 0,
  );

  /// Libellé de bouton et d'action secondaire.
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700), FontVariation('wdth', 100)],
    height: 1.3,
    letterSpacing: 0,
  );

  /// Texte appuyé : nom de produit, valeur d'une ligne, onglet.
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700), FontVariation('wdth', 100)],
    height: 1.3,
    letterSpacing: 0,
  );

  /// Texte courant. **Taille minimale du texte courant.**
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation('wght', 500), FontVariation('wdth', 100)],
    height: 1.45,
    letterSpacing: 0,
  );

  /// Métadonnées : horodatage, numéro, stock, message sous un champ.
  static const TextStyle meta = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600), FontVariation('wdth', 100)],
    height: 1.35,
    letterSpacing: 0,
  );

  /// Métadonnées secondaires, moins appuyées que [meta].
  static const TextStyle metaRegular = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation('wght', 500), FontVariation('wdth', 100)],
    height: 1.35,
    letterSpacing: 0,
  );

  /// Légende sous un indicateur (force du PIN, étape).
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation('wght', 500), FontVariation('wdth', 100)],
    height: 1.35,
    letterSpacing: 0,
  );

  /// Nom de la boutique en tête du menu latéral.
  static const TextStyle navTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 108)],
    height: 1.2,
    letterSpacing: 0,
  );

  /// Libellés de la barre de navigation uniquement.
  static const TextStyle navLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600), FontVariation('wdth', 100)],
    height: 1.2,
    letterSpacing: 0,
  );
}
