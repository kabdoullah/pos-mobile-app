# Design system de la refonte : de la maquette à Flutter

Source : planches `DS-*` du « Design définitif » (voir [README](README.md)). Direction : **« Les touches, avec la liste du ticket »**. Ce qui se touche a un bord inférieur marqué ; le reste est du texte sur blanc, séparé par des filets.

Trois règles de composition :

1. Une seule touche cacao par écran : l'action principale.
2. Un choix sélectionné est or pâle, cerclé de cacao.
3. Le vert, l'orange et le rouge ne servent qu'à un état, toujours avec un mot ou une icône.

## 1. Couleurs

Les jetons d'`AppColors` gardent leur nom quand leur rôle ne change pas : les 195 appels existants restent valables. **★** = jeton à créer.

| Rôle | Jeton `AppColors` | Clair, avant → après | Sombre, avant → après |
|---|---|---|---|
| Fond | `canvas` | `#F0EEE9` → `#FFFFFF` | `#151713` → `#14100C` |
| Touche, champ, carte | `surface` | `#FFFFFF` → `#FFFFFF` | `#1E211D` → `#261E17` |
| Zone de repos | `surfaceSunken` | `#EAE7E1` → `#F5F3F2` | `#282C27` → `#211A14` |
| Séparateur | `border` | `#E5E2DA` → `#EAE6E3` | `#33382F` → `#362C23` |
| Contour de champ | `borderStrong` | `#848880` → `#8C827B` | `#737869` → `#9C8F84` |
| Contour de touche | ★ `keyBorder` | `#DAD3CE` | `#43372C` |
| Bord inférieur de touche | ★ `keyEdge` | `#C9BFB8` | `#0B0806` |
| Texte | `textPrimary` | `#252923` → `#1C1107` | `#F1F0EB` → `#F5F0E8` |
| Texte secondaire | `textSecondary` | `#63675F` → `#5C534D` | `#A5AAA0` → `#CFC3B8` |
| Action | `action` | `#A8653D` → `#9A5527` | `#C98D69` → `#A65D2C` |
| Texte sur action | `onAction` | `#FFFFFF` | `#1F140D` → `#FFFFFF` |
| Bord inférieur de l'action | ★ `actionEdge` | `#6E3A17` | `#64360F` |
| Fond choisi | `actionSubtle` | `#F1E4DA` → `#FEF3C7` | `#3D3125` → `#48371A` |
| Texte sur fond choisi | `onActionSubtle` | `#945935` → `#1C1107` | `#E0B497` → `#F5F0E8` |
| Contour choisi | ★ `selectedBorder` | `#9A5527` | `#E3A979` |
| Lien | `actionText` | `#945935` → `#8A4A20` | `#C98D69` → `#E3A979` |
| Réussite, et son fond | `success`, `successSubtle` | `#166534`, `#E9F5ED` | `#8AD6A0`, `#14301F` |
| À surveiller, et son fond | `warning`, `warningSubtle` | `#8A4B00`, `#FFF2DE` | `#F6C77F`, `#37280C` |
| Erreur, et son fond | `error`, `errorSubtle` | `#B3261E`, `#FDEDEB` | `#FFB4AB`, `#3B1916` |
| Barre du graphique, en cours | ★ `chartActive` | `#9A5527` | `#E3A979` |
| Barre du graphique, autres | ★ `chartMuted` | `#F1D6C1` | `#4A3A2C` |

Écarts à connaître :

- **`performance*` et `compare*` (sarcelle, indigo) disparaissent.** 19 usages dans 2 fichiers (`today_summary.dart`, `activity_timeline.dart`). Ils ont reçu des valeurs du nouveau système en P1 et sont supprimés depuis la P10.
- **`ColorScheme.secondary`** valait la couleur de réussite ; la maquette y met la couleur de lien. Un seul écran la lisait, le scanner de produit (cadre de visée) : il utilise désormais `AppColors.onCamera`, lisible sur l'image de la caméra dans les deux thèmes.
- **`action` ne sert plus qu'aux fonds.** En sombre, la nouvelle valeur n'atteint pas 4,5:1 sur le fond de l'app : les textes, icônes et contours qui l'utilisaient passent à `actionText` ou `selectedBorder`.
- **Fond et surface deviennent tous deux blancs en clair.** Les blocs distingués par leur seule couleur (`FlatList`, `AppCard`, supprimés depuis la P12) reposent désormais sur les filets.
- **`textDisabled`** n'est pas défini par la maquette. Une touche inactive y est une zone de repos avec un texte secondaire : on supprime ce jeton au profit de cette règle.

### Contrastes mesurés

| Paire | Clair | Sombre | Seuil |
|---|---|---|---|
| Blanc sur action | 5,67 | 4,97 | 4,5 |
| Texte secondaire sur zone de repos | 6,78 | 9,94 | 4,5 |
| Lien sur fond | 6,82 | 9,21 | 4,5 |
| Texte sur fond choisi | 16,65 | 10,08 | 4,5 |
| Réussite, à surveiller, erreur sur leur fond | 6,37 ; 6,16 ; 5,76 | 8,29 ; 9,10 ; 9,25 | 4,5 |
| Contour de champ | 3,75 | 5,21 | 3 |
| Contour choisi | 5,67 | 9,21 | 3 |
| **Contour de touche** | **1,48** | **1,64** | 3 |

Le contour d'une touche au repos est sous 3:1. C'est admis **si le libellé ou l'icône suffit à identifier la commande**. Conséquence : une touche ne doit jamais n'avoir qu'un contour pour se signaler.

## 2. Typographie : Archivo

La maquette charge Archivo en police variable et utilise deux axes : la graisse (500 à 850) et la **largeur** (100 à 112 %). La largeur donne leur allure aux titres et aux montants.

| Rôle maquette | Style `AppTypography` | Taille / interligne | Graisse / largeur | Avant |
|---|---|---|---|---|
| Montant du jour, sur l'Accueil | ★ `figureDisplay` | 52 / 1,1 | 800 / 108 | 32 |
| Montant principal des autres écrans | `figureHero` | 40 / 1,1 | 800 / 108 | 32 |
| Montant à saisir | `figureInput` | 26 / 1,2 | 750 / 108 | 28 |
| Montant mis en avant | `figureLarge` | 22 / 1,2 | 800 / 108 | 24 |
| Titre d'un écran d'entrée (P4) | ★ `entryTitle` | 30 / 1,12 | 850 / 112 | 24 |
| Titre d'onglet, accueil par le prénom | ★ `tabTitle` | 28 / 1,15 | 850 / 112 | 22 |
| Titre d'onglet sur iPhone (P6a) | ★ `tabTitleIos` | 31 / 1,15 | 850 / 112 | 22 |
| Titre d'onglet sur tablette (P6a) | ★ `tabTitleWide` | 26 / 1,15 | 850 / 112 | 22 |
| Quantité saisie en grand (P6a) | ★ `figureQuantity` | 36 / 1,1 | 800 / 112 | 28 |
| Montant d'un bandeau : monnaie, reste (P6b) | ★ `figureBanner` | 28 / 1,1 | 800 / 108 | — |
| Prix d'une tuile (P6a) | ★ `price` | 17 / 1,22 | 800 / 100 | 14 |
| Titre d'étape, d'état vide | ★ `stepTitle` | 25 / 1,15 | 850 / 110 | 22 |
| Titre d'écran avec retour | `screenTitle` | 21 / 1,15 | 800 / 108 | 22 |
| Section | `sectionTitle`, `groupTitle` | 19 / 1,2 | 800 / 108 | 20, 16 |
| Action principale | ★ `actionLabel` | 19 | 800 / 106 | 16 |
| Ligne, prix, bouton | `bodyStrong`, `label` | 16 / 1,3 | 700 / 100 | 16 |
| Explication | `body` | 16 / 1,45 | 500 / 100 | 16 |
| Complément | `meta`, `metaRegular`, `caption` | 15 / 1,35 | 600 et 500 / 100 | 14, 13 |
| Boutique, menu latéral | ★ `navTitle` | 17 / 1,2 | 800 / 108 | |
| Onglet Android | `navLabel` | 12 | 600 / 100 | 12 |

Les tailles viennent de `DS-Typographie`. Les couples graisse / largeur sont les plus fréquents, mesurés sur les 225 maquettes claires. « FCFA » s'affiche à la moitié de la taille du montant (`AmountDisplay`).

**État vide.** `heading` garde 18 / 600 jusqu'à P2, où `EmptyState` prend `stepTitle`.

**Milliers.** Archivo n'a pas l'espace fine de `fr_FR` ; `formatAmount` la remplace déjà par une espace insécable, qu'Archivo contient. Un test le garantit.

**Fichier.** `Archivo[wdth,wght].ttf`, 659 Ko, licence OFL. Il remplace les trois fichiers Inter (1,23 Mo) : une fois compressé dans l'app Android, le gain est de 336 Ko (mesuré en P1). Rendu vérifié sous Flutter 3.44 dans un projet jetable : graisse 850 et largeur 112 s'appliquent.

**Piège.** Avec une police variable pilotée par `fontVariations`, `copyWith(fontWeight: …)` reste **sans effet**, car l'axe `wght` garde la valeur du style (vérifié : largeur du texte identique au point près). Or l'app contient **31 surcharges de `fontWeight` dans 24 fichiers**. P1 fournit `AppTypography.weight(style, 700)` et remplace ces surcharges, avec un test qui interdit d'en recréer.

## 3. Formes, relief, tailles

| Élément | Valeur | Jeton |
|---|---|---|
| Espacements | 4, 8, **12**, 16, **20**, 24, 32, 48 | ★ `AppSpacing.s12`, `s20` ; 64 disparaît |
| Bord d'écran ; entre touches ; dans une ligne ; entre sections | 16 ; 8 ; 12 ; 24 | |
| Rayon : filtre, touche et bandeau, grand bloc d'état, feuille | 10, 12, 16, 24 | ★ `radiusFilter`, `radiusKey`, `radiusBanner`, `radiusSheet` |
| Rayon iPhone : dialogue, feuille flottante | 30, 34 | ★ `radiusDialogIos`, `radiusSheetIos` |
| Relief | bord intérieur bas de 4 (3 pour −/+, aucun pour les filtres et choix rapides), sans flou | ★ `KeyDecoration` |
| Contour de touche ; choisi | 1,5 ; 2 | |
| Action principale | 62 | `buttonHeight` : 56 → 62 |
| Action secondaire, champ, choix de paiement | 52 à 58 | `buttonHeightSm` : 48 → 52 |
| Champ de montant | 60 | ★ `amountFieldHeight` |
| Filtre, −/+, lien | 44, et 48 de zone tactile sur Android | `minTapTarget` |
| Ligne de liste | 64 à 68 | ★ `rowHeight` |

**États d'une touche** : au repos, appuyée (descend de 2, le bord passe de 4 à 2), choisie (or pâle, contour de 2 et bord de 4 en cacao ; sans bord pour un filtre), inactive (zone de repos, sans relief), en cours (indicateur dans la touche, largeur constante).

**Champ actif** : contour de 2 dans la couleur du texte (relevé sur les maquettes).

**Hauteurs.** Action principale 62, bouton 52, champ 52, recherche 50, champ de montant 60 : appliquées en P2. Ce sont des minimums, la touche grandit avec le texte.

## 4. Mouvement

| Moment | Durée | Vibration | Jeton |
|---|---|---|---|
| Appui sur une touche | 80 ms | aucune | ★ `press` |
| Ajout au panier | 220 ms | légère | ★ `addToCart` |
| Dépassement du stock | 200 ms | avertissement | ★ `warn` |
| Ouverture d'une feuille | 240 ms | aucune | ★ `sheet` |
| Changement d'onglet | 240 ms | sélection, sur iPhone | ★ `tab` |
| Grille ↔ liste | 180 ms, position gardée | aucune | ★ `viewSwitch` |
| Vente validée | 320 ms, `easeOutBack` | succès | ★ `success` |
| Chargement | respiration 1,1 s | aucune | ★ `breathing` |

Courbe commune : `easeOutCubic`. Si le système demande de réduire les animations, l'état final s'affiche directement. Aujourd'hui, 8 fichiers seulement respectent ce réglage, pour 29 fichiers qui contiennent des durées : un point d'entrée unique, `AppMotion.of(context)`, s'en charge.

## 5. Icônes

La maquette nomme des icônes **Phosphor**. Les cinq onglets utilisent les tracés d'origine ; les autres sont redessinées dans les maquettes, avec la consigne d'utiliser les vraies dans l'app.

**`phosphor_flutter` est inutilisable.** Sa dernière version (2.1.0, mai 2024) étend `IconData`, devenue `final` : la compilation échoue sous Flutter 3.44.

> Error: The class 'IconData' can't be extended outside of its library because it's a final class.

Solution proposée (arbitrage A-01) : embarquer les polices Phosphor officielles (licence MIT) et déclarer nos propres constantes `AppIcons`. Aucune dépendance ajoutée, rendu vérifié sous Flutter 3.44. Flutter retire à la compilation les glyphes inutilisés : une quarantaine d'icônes ne pèse que quelques kilo-octets.

L'app compte 158 usages d'icônes Material dans 67 fichiers (80 icônes distinctes), plus `StrokeIcon`. Le remplacement se fait écran par écran, avec sa phase.

## 6. Composants

| Composant actuel | Évolution | Phase |
|---|---|---|
| `ButtonFrame`, `PrimaryButton`, `SecondaryButton` (97 usages) | Relief, descente à l'appui, hauteurs ; **signatures inchangées** | P2 |
| 86 boutons Material bruts dans 45 fichiers | Remplacés par `PrimaryButton`, `SecondaryButton` ou ★ `LinkAction` | avec chaque écran |
| `SegmentedControl`, `QuickChoiceButton` | Deux touches séparées ; choisi en or pâle | P2 |
| `UnderlineTabs` | Remplacé par ★ `FilterKeys` (filtres en touches) | P2 |
| `QuantityStepper` | Touches − et + de 44 séparées | P2 |
| `AppTextField`, `AppSearchBar` | Étiquette toujours visible, contour de champ | P2 |
| `AmountDisplay` | FCFA à demi-taille, réduction si le montant ne tient pas | P2 |
| `DefinitionRow` | Filets, sans carte. `AppCard`, `FlatList` et `AppListGroup`, plus utilisés, sont supprimés en P12 | P2, P12 |
| `EmptyState`, `SkeletonBox`, `StatusIndicator` | Nouveau style ; ★ `NoticeBanner` regroupe les bandeaux | P2 |
| `OfflineStatusIndicator`, `ConnectionRequired` | Textes de la planche `DS-Messages` | P2 |
| `AppDialog`, `ConfirmDialog`, feuilles (24 appels) | ★ `showAppSheet`, un seul point d'entrée, Android et iPhone | P2 |
| `StrokeIcon` | Remplacé par `AppIcons` ; seul le colis des produits sans photo reste (`PackageIcon`) | P1 à P3, P12 |
| ★ `SaleCatalogView`, `SaleProductTile`, `SaleLayoutToggle`, `SaleCartPanel` ; `SaleProductRow` refaite | Vendre : catalogue, tuile, choix grille ou liste, panier à droite | P6a |
| ★ `ProductPictogram` (dans `ProductThumbnail`) | Sans photo : dessin selon le nom, sinon deux initiales. Partout où un produit a une image | P6a |
| ★ `PageAppBar`, `PanelHeader`, `TabTitle`, `BottomActionBar`, `ContentWidth` | En-têtes de page, de panneau et d'onglet ; action fixée en bas ; colonne de 640 au plus sur tablette | P7 |
| ★ `IconRow`, `IconTile` | Ligne avec icône, titre, détail et filet | P7 |
| `ProductSearchBar`, `TabBackScope` | Venus de Vendre, partagés avec Stock | P7 |
| ★ `AdaptiveShell`, `SplitView` | Barre, rail ou menu latéral ; liste et détail | P3 |
| ★ `showTour`, `TourLauncher`, `TourTarget` (`onboarding`) | Visites guidées : voile percé, cadre ambré, bulle avec flèche. Composants de l'app, sans dépendance | P12 |
| ★ `DashedRule` | Filet en pointillés du ticket ; remplace `ZigzagClipper`, supprimé car plus utilisé | P8 |
| ★ `RangeCalendar` (`sales`) | Choix d'une période sur un mois, 90 jours en arrière ; aussi utilisé par Activité | P8 |
| `SectionHeader` | Titre centré dans ses 44 de haut, comme les maquettes | P8 |
| ★ `ShellFrame` (`core/router`) | Menu de gauche autour des pages ouvertes par-dessus les onglets, sur tablette. Demande une confirmation si une saisie est en cours | P9 |
| ★ `CashPage` (`cash_register`) | Page de caisse : une colonne sur téléphone, deux sur tablette et en paysage, bouton fixé en bas | P9 |
| ★ `CountResult`, `CashCalculation` (`cash_register`) | Attendu, compté et écart ; détail du calcul. Remplacent `DiscrepancyBadge` et `CashSummaryCard`, supprimés car plus utilisés | P9 |
| ★ `popOnce` | Ferme une feuille ou une fenêtre une seule fois, même après deux appuis | P9 |
| `AppTextField.counterFrom` | Le compteur de caractères n'apparaît qu'à l'approche de la limite. Sans ce réglage, rien ne change | P9 |
| ★ `ShellPage` (`core/router`) | Page ouverte par-dessus un onglet : en-tête, retour et menu de gauche sur tablette | P10 |
| ★ `LinkRow`, `RowCaret`, `PanelBackKey` | Ligne qui ouvre une page, sa flèche ; touche de retour d'un panneau | P10 |
| `IconRow.isStacked`, `IconRow.subtitleSpan` | Action sous le texte quand il est agrandi ; détail avec une partie en couleur | P10 |
| `ShellPage` : `actions`, `bottom`, `isPanel` | Actions d'en-tête, bouton fixé en bas, effacé pendant une saisie sur téléphone couché ; la même page se pose à droite d'une liste | P11 |
| ★ `UnsavedForm` | Formulaire de réglages : confirmation avant de quitter une saisie non enregistrée | P11 |
| ★ `SelectedRowFrame` | Ligne choisie dans une liste à deux panneaux ; partagée par Équipe et Paramètres | P11 |
| ★ `SettingsGroup`, `SettingsRow`, `AppearanceRow` (`settings`) | Groupes et lignes des Paramètres. Remplacent `SettingsSection`, supprimée | P11 |
| ★ `PlanCard` (`subscription`) | Une formule : prix, contenus, touche. Or pâle pour celle de la boutique | P11 |
| `IconRow.hasDivider`, `IconRow.subtitleMaxLines` | Ligne seule sans filet ; détail limité en hauteur | P11 |
| `PageAppBar.backLabel` | Nom de l'écran précédent sur iPhone, seulement s'il tient en entier | P11 |
| ★ `ActivityRow` (`activity`) | Une opération du journal. Remplace `ActivityTimeline`, supprimée car plus utilisée | P10 |

### Règles d'usage (P2)

- **Touche** : `KeySurface` dessine le relief et les états ; `PrimaryButton`, `SecondaryButton`, `SegmentedControl`, `FilterKeys`, `QuickChoiceButton` et `QuantityStepper` s'appuient dessus. Un texte posé juste avant une touche, dans la même colonne, se mêle à son nom pour le lecteur d'écran : entourer la touche d'un `Semantics(container: true)` à cet endroit (voir `PlanCard`). Ne pas le faire pour toutes les touches : sur un écran avec clavier, leur position lue resterait en retard après la fermeture du clavier. Ne pas redessiner une touche dans un écran.
- **Feuille** : toujours `showAppSheet`. Un test refuse tout autre appel à `showModalBottomSheet`.
- **Bandeau** : toujours `NoticeBanner`, avec une icône et un titre ou une phrase.
- **Montant à annoncer au client** (monnaie à rendre, reste en mobile money) : `AmountBanner`. Le montant passe sous le libellé quand la place manque ; il n'est jamais coupé.
- **Boutons qui se suivent à la même place** : `LateTapGuard`, pour qu'un double appui ne touche pas l'étape suivante.
- **Feuille ouverte à la suite d'une autre** : `isDismissible: false`, sinon le second appui d'un double appui la referme.
- **Champ dont le résultat s'affiche dessous** : `visibleBelow`, pour que le clavier ne le cache pas.
- **Étapes de vente** (`SaleStepLayout`) : la même vue sert au téléphone (`page`), au téléphone en paysage (`compact`) et au panneau de la tablette (`panel`). Elle suit la place reçue, pas l'écran.
- **Libellé trop long** : deux lignes, jamais « … ». Dans un bouton, le montant reste avec « FCFA ».
- **Mesure dans un nom** : `keepMeasureTogether`, pour ne jamais couper « 5 kg » en fin de ligne.
- **Montant dans un texte composé** : `amountSpan`.
- **Clavier ouvert** : `KeyboardBuilder` ; dans un onglet, `MediaQuery` ne l'annonce pas.
- **En cours** : le rond est accompagné d'un mot, la touche ne répond plus.

## 7. Largeurs d'écran

| Espace disponible | Navigation | Disposition |
|---|---|---|
| Largeur < 600 | Barre basse | Une colonne ; grille à 2 colonnes |
| 600 à 1199 | Rail de 92 | Deux panneaux : catalogue et panier, liste et fiche |
| ≥ 1200 | Menu latéral avec libellés | Deux panneaux, grille plus large |
| Téléphone Android en paysage | Rail | Deux panneaux, en-têtes compacts |
| iPhone en paysage | Barre d'onglets flottante | Deux panneaux |

`navigationLayoutFor` (`main_shell.dart`) choisit la forme d'après la fenêtre, pas d'après l'appareil : un iPad en écran partagé étroit reçoit la barre d'un iPhone. Dans les pages, la règle est la même : **mesurer l'espace reçu par le widget** (`LayoutBuilder`, ou `SplitView` pour une liste et son détail), car le rail et le menu en prennent une partie.

| Forme | Mesures |
|---|---|
| Barre Android (`AppTabBar`) | Onglet de 64, pastille de 60 × 32, icône de 25, libellé 12 |
| Barre iPhone (`NativeTabBar`) | Vraie `UITabBar` : iOS décide de ses mesures |
| Rail (`AppRail`) | 92 de large, logo de 44, onglets de 68 ; 84 sans logo sous 480 de haut |
| Menu latéral (`AppSidebar`) | 232 de large, nom de la boutique, lignes de 52 |

Sur iPhone, les pages passent sous la barre translucide. La marge à laisser en bas est annoncée par `MediaQuery.paddingOf(context).bottom` : toute page d'onglet l'ajoute à la fin de son contenu.
