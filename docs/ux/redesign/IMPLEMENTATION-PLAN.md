# Refonte UI/UX de Ma Caisse : plan d'implémentation

> **Pour l'agent qui exécute :** utiliser `superpowers:executing-plans`, tâche par tâche. **S'arrêter à la fin de chaque phase et attendre la validation explicite de l'utilisateur.**

**But :** reproduire fidèlement le « Design définitif » dans l'app existante, sans changer une règle métier.

**Architecture :** on change d'abord les fondations (jetons, police, icônes), puis les composants partagés en gardant leurs signatures, puis la navigation, puis chaque module. Les couches `data` et `domain` ne bougent pas. La grille de tests visuels est posée avant tout changement.

**Technique :** Flutter 3.44, Dart 3.12, Riverpod, GoRouter, Drift. Aucune dépendance ajoutée pour les visites guidées (A-04).

**Référence :** [DESIGN-SYSTEM](DESIGN-SYSTEM.md), [SCREEN-MAPPING](SCREEN-MAPPING.md), [DECISIONS-TRACKING](DECISIONS-TRACKING.md), [REGRESSION-TESTS](REGRESSION-TESTS.md).

## Contraintes globales

- Aucun changement des contrats API, du backend, de Drift ou des règles métier sans accord écrit.
- Le design définitif fait foi pour l'apparence ; le code actuel fait foi pour le comportement. Une contradiction se signale avant d'être tranchée.
- Une fonction non dessinée n'est pas développée : elle va dans la liste des évolutions.
- Aucune donnée fictive, aucun composant de démonstration dans `lib/`.
- Montants en `Decimal`, textes en français, documentation des API publiques, guillemets simples (règles de `CLAUDE.md`).
- `make format && make analyze` avant chaque commit ; CI : `flutter analyze --fatal-infos`.
- Aucun commit, push ou fusion sans autorisation. Pas de mention de co-auteur IA.

## Points de vigilance

Ce que les tests doivent attraper en priorité, du plus probable au moins probable :

1. **Rotation pendant une vente** : le passage d'une à deux colonnes ne doit perdre ni panier, ni montant saisi, ni mode de paiement (P6).
2. **Double appui sur « Valider la vente »** pendant l'animation de 80 ms : une seule vente enregistrée (P6).
3. **Montant à 9 chiffres et texte agrandi à 200 %** sur 320 de large : rien de coupé (P2, puis chaque écran).
4. **Comptage à l'aveugle** : l'affichage à deux panneaux ne doit jamais montrer le montant attendu avant la saisie (P9).
5. **Préférence liste ou grille existante** : un commerçant qui a choisi la liste la garde (P6).

---

## 1. Résultat de l'audit

| Sujet | Constat |
|---|---|
| Version | 1.9.0+18, `origin/main` 556f74e |
| Taille | 57 617 lignes de code non généré, dont 33 836 de présentation ; 30 composants partagés |
| Analyse statique | Aucun problème |
| Tests | **1 207 réussis, 0 échec**, 138 fichiers, 2 min 33 s |
| Tests visuels | **Aucun** golden, aucun test d'intégration |
| Styles centralisés | Bon : 0 couleur en dur dans les écrans, 476 usages d'`AppTypography`, 195 d'`AppColors` |
| Styles dispersés | 31 surcharges de graisse, 63 rayons, 91 marges chiffrées, 45 durées, 158 icônes Material, 86 boutons bruts |
| iPhone | 0 composant Cupertino : l'app a l'allure d'Android |
| Tablette | 3 écrans adaptés sur une trentaine ; barre basse partout |

**Conséquence.** Le thème bien centralisé rend P1 et P2 très rentables : une grande partie des écrans prendra les nouvelles couleurs et la nouvelle police sans être touchée. Le vrai travail est dans P3 et P6 (deux panneaux, iPhone).

**Tests existants.** 53 fichiers cherchent des textes à l'écran ; 3 seulement cherchent des icônes. Changer un libellé cassera donc des tests, changer un style presque aucun. On modifie un test **uniquement** quand la maquette change le texte, jamais pour faire passer un comportement différent.

### Défauts déjà présents, à ne pas confondre avec des régressions

| Défaut | Où | Suite |
|---|---|---|
| iPad, mode liste : bandes beiges en haut et en bas des cartes produit | `product_browser.dart`, visible sur la capture 1.9.0 | Disparaît en P6 |
| Le caissier voit le prix d'achat et la marge sur la fiche produit | `product_detail_page.dart:187-204` | B-01, P7 |
| Heure des mouvements de stock non convertie en heure locale | `stock_movement_mappers.dart`, déjà au backlog | Hors refonte |
| `docs/flavors.md` : adresses d'API et identifiants périmés | documentation | Hors refonte |

## 2. Ordre des phases

L'ordre proposé dans le brief est bon et je le garde, avec trois ajustements :

- **La grille de tests visuels entre en P1**, avant le premier changement de couleur : sans elle, aucune régression visuelle n'est détectable.
- **P3 commence par un prototype de la barre native iPhone**, jeté s'il échoue. C'est la seule vraie inconnue technique.
- **P6 est coupée en deux validations** : 6a Vendre, 6b Encaisser et confirmation. C'est le parcours qui fait vivre les commerçants.

| Phase | Contenu | Dépend de | Taille | Risque |
|---|---|---|---|---|
| P0 | Audit et préparation | | faite | |
| P1 | Fondations : police, couleurs, formes, mouvement, icônes, tests visuels | P0 | M | Moyen |
| P2 | Composants partagés | P1 | L | Moyen |
| P3 | Navigation et socle adaptatif | P2 | L | Élevé |
| P4 | Connexion et inscription | P2 | M | Élevé |
| P5 | Accueil et statistiques | P3 | M | Moyen |
| P6a, P6b | Vendre ; encaisser | P3 | XL | **Critique** |
| P7 | Produits et stock | P3 | L | Élevé |
| P8 | Historique et retours | P6b | L | **Critique** |
| P9 | Caisse | P3 | L | **Critique** |
| P10 | Équipe, activité, appareils | P3 | M | Élevé |
| P11 | Paramètres et abonnement | P3 | L | Élevé |
| P12 | Visites guidées et finitions | P5 à P11 | M | Moyen |
| P13 | Validation finale | toutes | M | |

## 3. Migration et branches

**L'app reste publiable à tout moment depuis `main`.** Une refonte à moitié faite ne peut pas partir en production : deux allures se mélangeraient.

```
main ──────────●─────────── correctifs urgents ──────────●── version refondue
                \            (reportés dans refonte/ui)  /
refonte/ui       ●────●────●────●── … ──────────────────●
                 P1   P2   P3   P4
```

- **`refonte/ui`** : branche d'intégration, créée depuis `origin/main`.
- **Une branche par phase**, créée depuis `refonte/ui`, avec une PR vers `refonte/ui` : `docs/refonte-p0`, `feat/refonte-p1-fondations`, `feat/refonte-p2-composants`, `feat/refonte-p3-navigation`, `feat/refonte-p4-connexion`, `feat/refonte-p5-accueil`, `feat/refonte-p6a-vendre`, `feat/refonte-p6b-encaisser`, `feat/refonte-p7-stock`, `feat/refonte-p8-historique-retours`, `feat/refonte-p9-caisse`, `feat/refonte-p10-equipe`, `feat/refonte-p11-parametres`, `feat/refonte-p12-visites`, `feat/refonte-p13-validation`.
- La CI tourne déjà sur toutes les PR, quelle que soit la branche visée.
- `main` est fusionnée dans `refonte/ui` au début de chaque phase et après chaque correctif publié.
- Fin de P13 : une PR `refonte/ui` → `main`, puis une version 2.0.0. **Retour arrière** : tant que cette PR n'est pas fusionnée, rien ne change pour les commerçants ; ensuite, republier la version précédente.

**Pourquoi pas un interrupteur ancien / nouveau design ?** Il faudrait garder les deux versions de 34 000 lignes d'interface et doubler les tests. Le risque dépasse le bénéfice.

**Travail dans un dossier séparé** : `../pos-mobile-app-refonte` (worktree Git). Ton dossier habituel, ses modifications en cours et tes 4 remises de côté ne sont pas touchés.

---

## 4. Phase 1 en détail

> **Écarts décidés pendant P1** : `figureHero` vaut 40 et `figureDisplay` 52 (Accueil) ; les hauteurs de boutons et de champs changent en P2 ; les polices des tests se chargent par `loadAppFonts()`, sans modifier `flutter_test_config.dart`. Raisons dans [PROGRESS](PROGRESS.md).

Aucun écran n'est redessiné en P1. Après cette phase, l'app a ses nouvelles couleurs et sa nouvelle police, mais encore ses anciennes formes : c'est attendu.

### Tâche 1 : grille de tests visuels

**Fichiers** : créer `test/golden_harness.dart`, `test/golden_reference_test.dart`, `test/goldens/` ; modifier `test/flutter_test_config.dart`.

**Produit** :
- `Future<void> loadAppFonts()`
- `Future<void> pumpGolden(WidgetTester tester, Widget child, {Size size = const Size(390, 844), Brightness brightness = Brightness.light, double textScale = 1})`
- `const goldenSizes = <Size>[Size(320, 568), Size(360, 640), Size(390, 844), Size(430, 932), Size(600, 960), Size(768, 1024), Size(1024, 768), Size(1280, 800)]`

- [ ] Écrire le test qui rend `PrimaryButton`, `SecondaryButton`, `SegmentedControl`, `QuantityStepper`, `AppTextField` et `AmountDisplay` en clair et en sombre.
- [ ] Vérifier qu'il échoue faute d'images de référence.
- [ ] Charger les polices depuis `assets/fonts/` et `MaterialIcons`, enregistrer les images **avec l'ancien thème** : elles servent d'état « avant ».
- [ ] Ignorer la comparaison d'images hors macOS (`skip: !Platform.isMacOS`) : la CI tourne sous Ubuntu, où les lettres sont dessinées autrement. La CI n'est pas modifiée.
- [ ] `flutter test test/golden_reference_test.dart` → réussi.

### Tâche 2 : police Archivo

**Fichiers** : ajouter `assets/fonts/Archivo-Variable.ttf` et sa licence ; modifier `pubspec.yaml`, `lib/app/theme/app_typography.dart` ; créer `test/theme_typography_test.dart` ; modifier les 24 fichiers qui surchargent `fontWeight`.

**Produit** : les styles de [DESIGN-SYSTEM § 2](DESIGN-SYSTEM.md#2-typographie--archivo), `static TextStyle weight(TextStyle base, double wght)`.

- [ ] Écrire les tests :
```dart
test('le montant principal suit la maquette', () {
  final style = AppTypography.figureHero;
  expect(style.fontFamily, 'Archivo');
  expect(style.fontSize, 52);
  expect(style.fontVariations, contains(const FontVariation('wght', 800)));
  expect(style.fontVariations, contains(const FontVariation('wdth', 108)));
  expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
});

test('aucun écran ne surcharge fontWeight', () {
  final files = Directory('lib/features').listSync(recursive: true)
      .whereType<File>().where((f) => f.path.endsWith('.dart'));
  expect([for (final f in files) if (f.readAsStringSync().contains('fontWeight:')) f.path], isEmpty);
});
```
- [ ] Les voir échouer, puis changer la police et les styles.
- [ ] Remplacer les 31 surcharges par `AppTypography.weight(...)`.
- [ ] Retirer les trois fichiers Inter ; vérifier `grep -rn "Inter" lib pubspec.yaml` → aucun résultat utile.

### Tâche 3 : couleurs

**Fichiers** : modifier `lib/app/theme/app_colors.dart`, `test/core_dark_mode_contrast_test.dart`.

**Produit** : `keyBorder`, `keyEdge`, `actionEdge`, `selectedBorder`, `chartActive`, `chartMuted` dans `AppColors`.

- [ ] Étendre le test de contraste à toutes les paires de [DESIGN-SYSTEM § 1](DESIGN-SYSTEM.md#contrastes-mesurés), en clair et en sombre : 4,5 pour les textes, 3 pour les contours de champ et de choix.
- [ ] Remplacer les valeurs selon le tableau ; mettre à jour `copyWith` et `lerp`.
- [ ] Donner à `performance*` et `compare*` des valeurs provisoires : `chartActive`, `chartMuted`, `textSecondary`.
- [ ] Ne pas toucher `splashLight`, `splashDark` ni les couleurs de la caméra.

### Tâche 4 : formes et mouvement

**Fichiers** : modifier `app_spacing.dart`, `app_animations.dart` ; créer `lib/app/theme/key_decoration.dart`, `test/theme_key_decoration_test.dart`.

**Produit** :
- `enum KeyState { rest, pressed, selected, disabled }`
- `class KeyDecoration extends Decoration` avec `factory KeyDecoration.of(BuildContext context, {required KeyState state, bool primary = false, double edge = 4, double radius = AppSpacing.radiusKey})`
- `class AppMotion` avec `static Duration of(BuildContext context, Duration duration)`, qui rend `Duration.zero` si `MediaQuery.disableAnimationsOf(context)`.

- [ ] Tests : bord de 4 au repos et de 2 à l'appui ; aucun relief si inactif ; `AppMotion.of` nul quand les animations sont réduites.
- [ ] Implémenter, plus une image de référence des quatre états dans les deux thèmes.

### Tâche 5 : icônes

**Fichiers** : ajouter `assets/fonts/Phosphor.ttf`, `Phosphor-Fill.ttf` et leur licence MIT ; créer `lib/core/icons/app_icons.dart`, `test/app_icons_test.dart` ; modifier `pubspec.yaml`.

**Produit** : `abstract final class AppIcons`, une constante `IconData` par nom de la planche `DS-Icones`, et `…Fill` pour les cinq onglets.

- [ ] Test : une image de référence affiche les icônes avec leur nom ; aucune n'est un carré vide.
- [ ] Déclarer les constantes avec `const IconData(code, fontFamily: 'Phosphor')`, nécessaire pour que Flutter retire les glyphes inutilisés.
- [ ] Ne remplacer aucune icône d'écran dans cette phase.

### Tâche 6 : thème Material et documentation

**Fichiers** : modifier `app_theme.dart`, `CLAUDE.md` (section du thème), `docs/adr/README.md` ; créer `docs/adr/0013-design-system-les-touches.md`.

- [ ] Brancher boutons, champs, dialogues, feuilles, interrupteurs, cases et messages sur les nouveaux jetons.
- [ ] Écrire l'ADR : police variable, icônes embarquées, relief dessiné, solutions écartées.
- [ ] Lancer les 1 207 tests existants : tous verts, **sans en modifier un seul** hormis le test de contraste.
- [ ] Rendre les écrans de référence et les comparer aux captures « avant ».

**Fin de P1** : résumé, captures avant et après, puis arrêt pour validation.

---

## 5. Critères d'acceptation

### Communs à toutes les phases

- [ ] Analyse statique sans remarque, code formaté, suite de tests entièrement verte.
- [ ] Un test écrit avant pour chaque comportement modifié.
- [ ] Images de référence en 360, 390, 768 et 1024 de large, clair et sombre ; test sans débordement en 320 de large avec un texte à 200 %.
- [ ] Portrait et paysage ; zones tactiles de 44 au moins (48 sur Android) ; commandes nommées pour les lecteurs d'écran.
- [ ] Vérifié sur le simulateur iPhone. Android et appareils réels : indiqués comme testés seulement s'ils l'ont été.
- [ ] Comparaison côte à côte avec les maquettes, écarts restants listés.
- [ ] Parcours de non-régression du module rejoués ([REGRESSION-TESTS](REGRESSION-TESTS.md)).
- [ ] [DECISIONS-TRACKING](DECISIONS-TRACKING.md) et [PROGRESS](PROGRESS.md) à jour ; ta validation reçue.

### Propres à chaque phase

| Phase | Terminé quand |
|---|---|
| **P1** | Plus aucune trace d'Inter ; tous les contrastes du tableau testés ; taille de l'APK mesurée avant et après |
| **P2** | Signatures publiques inchangées ; chaque état dessiné (repos, appui, choisi, inactif, en cours) a son image ; double appui sur un bouton : une seule action |
| **P3** | Barre, rail et menu latéral aux largeurs 599/600 et 1199/1200 ; onglet, défilement et panier gardés à la rotation ; barre iPhone : décision A-03 documentée avec captures |
| **P4** | Connexion, inscription interrompue puis reprise, PIN faux, PIN bloqué, activation, hors ligne depuis plus de 7 jours : même comportement qu'avant |
| **P5** | Mêmes montants qu'avant pour un même jeu de données ; propriétaire, gérant et caissier vérifiés ; `performance*` et `compare*` supprimés de cet écran |
| **P6a** | Catalogue de 1 000 produits fluide (mesure en mode profil) ; grille ↔ liste sans perdre la position ; stock jamais dépassé ; recherche, scan et appui long conservés |
| **P6b** | Espèces, mobile money, mixte, remises, manque, caisse fermée ; double validation impossible ; vente hors ligne gardée ; retour arrière après la vente : panier vide, pas de seconde vente |
| **P7** | Le caissier ne voit ni prix d'achat ni marge ; catégories visibles sans menu ; prix, stock et doublons inchangés |
| **P8** | « Retourner des articles » visible sans défiler pour 3 articles, sur 360 × 640 ; retour partiel, total, refusé et hors ligne ; reçu d'origine inchangé |
| **P9** | Montant attendu jamais montré avant le comptage, y compris sur tablette ; explication obligatoire en cas d'écart ; passation facultative ; billets et pièces inclus dans Starter |
| **P10** | Code d'activation montré une seule fois ; révocation avec mot de passe ; retrait refusé s'il reste des ventes à envoyer |
| **P11** | Rubriques visibles identiques par rôle et par formule ; offres et prix venant toujours du serveur ; impression vérifiée sur une vraie imprimante, sinon signalée non testée |
| **P12** | 3 étapes au plus par visite ; jamais pendant une vente ; relance depuis Paramètres ; fonctionne hors ligne et avec un lecteur d'écran ; anciens jetons et composants inutilisés supprimés |
| **P13** | Tous les parcours critiques rejoués ; mise à jour depuis la 1.9.0 sans perte de données ; performances et taille comparées à la 1.9.0 |

---

## 6. Arbitrages

### À trancher avant P1

| N° | Question | Recommandation | Pourquoi |
|---|---|---|---|
| **A-01** | Icônes Phosphor : le paquet prévu ne compile pas avec notre version de Flutter | Embarquer les polices officielles, sans dépendance | Même dessin, rendu vérifié |
| **A-02** | Branches : une branche d'intégration, ou chaque phase dans `main` ? | Branche `refonte/ui` | `main` reste publiable pendant toute la refonte |

### À trancher au début de leur phase

| N° | Question | Recommandation | Phase |
|---|---|---|---|
| **A-03** | Barre d'onglets iPhone. Flutter ne dessine pas Liquid Glass : il faut intégrer la vraie barre d'iOS en Swift. Les maquettes utilisent des icônes Phosphor, D-03 demande des SF Symbols | **Tranché le 28 décembre 2026 : barre native adoptée**, après essai sur l'iPhone 12 Pro Max de l'utilisateur (« c'est fluide »). Icônes des maquettes. Repli possible : `useNativeTabBar` à `false` | P3 |
| **A-04** | Visites guidées : ajouter `showcaseview` 5.1.0 ? | **Tranché le 1er janvier 2027** : non, notre propre bulle. À l'essai, le cadre de `showcaseview` saute au lieu de glisser, n'a ni contour ambré ni flèche de la maquette, le lecteur d'écran lit l'écran dessous et « Retour » ne ferme pas la visite | P12 |
| **A-05** | Illustrations. D-06 les choisit par **catégorie** ; les maquettes en ont une par **produit** (riz, huile, savon) et affichent deux initiales sinon. Les catégories sont écrites librement par les commerçants | **Tranché le 28 décembre 2026** : photo, puis dessin si un mot connu figure dans le nom, puis deux initiales. Petite table de mots sur le téléphone, rien côté serveur | P6a |
| **A-06** | D-13 supprime « Premiers pas » et le tutoriel ; les maquettes les dessinent encore | **Tranché le 28 décembre 2026** : garder les écrans existants, redessinés, jusqu'à P12. Les retirer quand les visites fonctionnent : fait en P12 | P5, P12 |
| **A-07** | Vente enregistrée : feuille (D-09) ou plein écran (maquette) ? Et bouton principal : aujourd'hui, c'est l'impression ou WhatsApp | **Tranché le 28 décembre 2026** : plein écran, « Nouvelle vente » en bouton principal | P6b |
| **A-08** | Grille par défaut : pour tous, ou seulement les nouveaux ? | **Tranché le 28 décembre 2026** : grille si le commerçant n'a jamais choisi. Un choix déjà fait est gardé | P6a |
| **A-09** | « Espèces reçues » et « Rendu » sur une vente passée : l'app ne les enregistre pas (sauf la part en espèces d'un paiement mixte) | **Tranché le 29 décembre 2026** : le moyen de paiement seul ; les deux parts pour un paiement mixte | P8 |
| **A-10** | Décisions sans maquette : voir § 7 | Hors refonte, sauf demande contraire ; chacune passe d'abord par une maquette | |
| **A-11** | « Retourner des articles » : sous le total (D-20) ou fixé en bas (maquette) ? | **Tranché le 29 décembre 2026** : fixé en bas, visible sans défiler, même pour une longue vente | P8 |
| **A-12** | Profil puis PIN sur deux écrans (maquette), au lieu d'un seul | **Tranché le 28 décembre 2026 : deux écrans.** L'app s'ouvre sur le PIN du dernier profil : aucun appui de plus chaque jour | P4 |
| **A-13** | « Modifier le PIN » depuis « Mon compte » : l'app ne le propose qu'en cas d'oubli ou à l'inscription | **Tranché le 29 décembre 2026** : ajouté. Internet et mot de passe du compte ; l'ancien code vaut jusqu'à l'enregistrement du nouveau | P11 |

### Tranché pendant la P11, le 29 décembre 2026

| Sujet | Maquette | Décision |
|---|---|---|
| Aperçu du reçu | Une vente d'exemple | La dernière vente du téléphone ; sans vente, « Vos articles et le total » |
| Référence du paiement Wave | Absente | Gardée, facultative |
| « Mon abonnement » pendant une vérification | Message et détail de la demande | Suivie, puis la formule en vigueur, sans bouton |

### Tranché pendant la P10, le 29 décembre 2026

| Sujet | Maquette | Décision |
|---|---|---|
| Propriétaire dans « Équipe » | Montant du jour et flèche | Suivie : sa fiche se lit, sans action |
| Période d'« Activité » à l'ouverture | Aujourd'hui | Suivie, au lieu des 7 jours actuels, toujours au choix |
| Version de l'app dans « Appareils » | Absente | Gardée |

### Tranché pendant la P9, le 29 décembre 2026

| Sujet | Maquette | Décision |
|---|---|---|
| Montant du tiroir dans « Passer la main » | Affiché | Caché : la personne qui clôture ensuite ne doit pas le connaître avant de compter |
| Chiffres de « Caisse clôturée » | « Votre journée », sans dire lesquels | Ceux du jour, comme l'accueil. Le caissier : ses ventes seulement, sans le bénéfice |
| Billets, pièces, entrées et sorties d'une session passée | Absents | Gardés, repliés |

### Tranché pendant la P6a, le 28 décembre 2026

| Sujet | Maquette | Décision |
|---|---|---|
| Raccourcis 1, 5, 10, 25 de la feuille « Quantité » | Absents | Gardés, sous la quantité |
| Filtres par catégorie, caisse fermée | Masqués | Masqués ; tout le catalogue s'affiche, le filtre revient à l'ouverture |
| « Créer « … » » après une recherche vide | Dessiné, absent de l'app | Ajouté : ouvre le formulaire actuel, nom déjà rempli, pour qui peut modifier le catalogue |

### Contradictions déjà réglées par tes messages

- **Police** : D-02 dit Manrope. Ton dernier choix est Archivo, et le design publié l'utilise.
- **« Design system de la V2 »** dans le brief : le design publié est celui de la V1 avec les nouvelles couleurs, comme tu l'as demandé ensuite. C'est lui la référence.
- **Prix d'achat** : le caissier ne doit pas le voir. **Assistance prioritaire** : comprise dans Business.

## 7. Évolutions séparées de la refonte

### Nécessitent un changement de règle, de données ou de serveur

| N° | Évolution | Ce qu'il faut | État |
|---|---|---|---|
| **B-01** | Masquer prix d'achat et marge au caissier | App seulement. Le serveur envoie toujours la donnée au téléphone : une vraie protection demanderait une évolution du backend | Décidé ; affichage en P7 |
| **B-02** | Garder le montant reçu et la monnaie rendue | Colonne Drift avec migration, contrat API, colonne serveur, synchronisation | À décider (A-09) |
| **B-03** | « Assistance prioritaire » dans Business | Liste des formules du serveur : l'app affiche ce qu'elle reçoit | Décidé, côté backend |
| **B-04** | Historique des paiements d'abonnement (D-29) | Route serveur ; aujourd'hui, seule la dernière demande est renvoyée | À décider |
| **B-05** | Activité : filtre par appareil, recherche (D-40) | Paramètres serveur ; la route filtre par date, membre et nature | À décider |
| **B-06** | Appareils d'un employé (D-39) ; dernier opérateur d'un appareil (D-41) | Données absentes de la réponse serveur | À décider |
| **B-07** | Paiement en deux fois : opérateur mobile money du reste (maquette `Encaisser-Mixte`) | Champ à enregistrer dans l'app, contrat API, colonne serveur : une vente mixte ne garde pas l'opérateur | À décider |

### Possibles dans l'app seule, mais sans maquette

| N° | Fonction | Décision |
|---|---|---|
| **F-01** | Panier dépliable sans quitter le catalogue, sur téléphone | D-07 |
| **F-02** | Graphique : montants au toucher, filtres Jour, Semaine, Mois | D-12 |
| **F-03** | Doublon : « consulter le produit et ajuster son stock » | D-15 |
| **F-04** | Inventaire physique : saisir la quantité comptée, l'app calcule l'écart | D-16 |
| **F-05** | Imprimer ou partager le rapport de clôture | D-25 |
| **F-06** | Recherche dans les paramètres et découpage en 9 sections | D-26 |
| **F-07** | Jours restants, comparaison des formules, rappels J-7 à J | D-29, D-30 |
| **F-08** | Recherche d'un profil | D-35 |
| **F-09** | Fiche employé en 3 onglets | D-39 |
| **F-10** | Alerte « opérations à vérifier » sur l'accueil du propriétaire | D-42 |
| **F-11** | Clavier de caisse avec 00 et 000 | D-48 |
| **F-12** | Aperçu PDF et ticket 58 mm dans les réglages du reçu | D-50 |
| **F-13** | Espèces : proposer 15 000 et 20 000 pour 9 000 FCFA. L'app propose les arrondis supérieurs à 1 000, 5 000 et 10 000 | Maquette `Encaisser-Especes` |

Fournisseurs et clients : **exclus** de la refonte.
