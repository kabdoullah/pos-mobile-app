# ADR-0013 : Design system « Les touches », police variable et icônes embarquées

## Statut

Accepté — 27 décembre 2026.

## Contexte

La refonte UI/UX (`docs/ux/redesign/`) remplace la palette « Cacao, Teal & Indigo », la police Inter et les icônes Material par un nouveau langage visuel : des touches avec un bord inférieur marqué, la police Archivo en plusieurs graisses et largeurs, et les icônes Phosphor.

Contraintes : l'app fonctionne hors ligne, ne doit pas grossir, et reste publiable pendant toute la refonte. Les écrans changent phase par phase : anciens et nouveaux composants cohabitent.

## Décision

- **Jetons conservés.** `AppColors`, `AppTypography`, `AppSpacing` et `AppAnimations` gardent leurs noms et changent de valeurs. Les écrans pas encore redessinés prennent les nouvelles couleurs sans être modifiés.
- **`action` est un fond, jamais un trait ni un texte.** En sombre, il est trop foncé pour être lu sur le fond de l'app. `actionText` sert aux liens, `selectedBorder` aux contours et icônes choisis.
- **Archivo en police variable**, un seul fichier. Chaque style fixe ses axes `wght` et `wdth` par `fontVariations`. L'axe l'emporte sur `fontWeight` : pour changer la graisse, on passe par `AppTypography.weight` ou `AppTypography.strong`. Un test refuse `fontWeight:` hors du thème.
- **Relief dessiné par `KeyDecoration`**, une `Decoration` interpolable : face, bord inférieur net, contour intérieur. Le relief ne change pas la taille de la touche.
- **Icônes Phosphor embarquées** (`assets/fonts/`, licence MIT) avec nos constantes `AppIcons`. Elles sont `const` : Flutter retire à la compilation les icônes inutilisées.
- **Animations** : `AppMotion.of(context, durée)` rend zéro si le téléphone demande de réduire les animations.
- **Images de référence** (`test/goldens/`) comparées sous macOS seulement : la CI, sous Ubuntu, dessine les lettres autrement.

## Alternatives considérées

### Paquet `phosphor_flutter`

Prévu par les maquettes. Sa version 2.1.0 étend `IconData`, devenue `final` : l'app ne compile pas sous Flutter 3.44.

### Paquet `google_fonts`

Télécharge les polices au premier lancement, ce qui ne convient pas à une app hors ligne, et ajoute une dépendance pour un seul fichier.

### Un fichier Archivo par graisse

Il en faudrait plus de dix : l'app utilise les graisses 500 à 850 et quatre largeurs.

### `BoxShadow` pour le relief

Flutter ne dessine pas d'ombre intérieure. Une ombre extérieure agrandit la touche et se voit autour de ses coins.

### Deux thèmes côte à côte, un par génération d'écrans

Évite tout changement sur les anciens écrans, mais double les jetons et les tests pendant toute la refonte.

## Conséquences

### Positives

- Aucune dépendance ajoutée.
- Les contrastes de toutes les paires de couleurs sont vérifiés par un test, en clair et en sombre.

### Négatives

- Jusqu'à la fin de la refonte, l'app mélange nouvelles couleurs et anciennes formes. La branche `refonte/ui` n'est pas publiée dans cet état.
- Les régressions d'image ne sont détectées que sur un Mac, pas par la CI.
- Une nouvelle icône demande d'ajouter sa constante à la main.

### Neutres

- `brand`, `performance*` et `compare*` ont des valeurs provisoires ; ils disparaissent avec les écrans qui les utilisent (P5 et P10).

## Critères qui justifieraient de revisiter cette décision

- `phosphor_flutter` recompile avec notre version de Flutter **et** l'app a besoin de bien plus d'icônes.
- La CI passe sous macOS : les images de référence pourraient alors y être vérifiées.
