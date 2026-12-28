# Avancement

| Phase | Statut | Branche | Validation |
|---|---|---|---|
| P0 Audit et préparation | Terminée | `docs/refonte-p0` | Validée le 27 décembre 2026 |
| P1 Fondations | Terminée | `feat/refonte-p1-fondations` | Validée le 28 décembre 2026 |
| P2 Composants partagés | Terminée | `feat/refonte-p2-composants` | Validée le 28 décembre 2026 |
| P3 Navigation | Terminée | `feat/refonte-p3-navigation` | Validée le 28 décembre 2026 |
| P4 Connexion et inscription | Terminée | `feat/refonte-p4-connexion` | Validée le 28 décembre 2026 |
| P5 Accueil | Terminée | `feat/refonte-p5-accueil` | Validée le 28 décembre 2026 |
| P6 à P13 | À faire | | |

Arbitrages rendus : A-01 (polices Phosphor embarquées) et A-02 (branche `refonte/ui`), le 27 décembre 2026 ; A-03 (vraie barre d'onglets d'iOS), A-12 (profils puis PIN, sur deux écrans) et A-06 (« Premiers pas » gardés, redessinés, jusqu'à la P12), le 28 décembre 2026.

## P5 — 28 décembre 2026

**Fait**

- Un seul grand montant en tête, l'écart avec hier à la même heure, puis les ventes heure par heure.
- Un bouton principal selon la situation : « Ouvrir la caisse » quand elle est fermée, « Nouvelle vente » sinon.
- La caisse en deux lignes ; bénéfice estimé, ventes et panier moyen sur une ligne ; alertes de stock.
- Accueil du caissier : ses ventes du jour, ses dernières ventes, la caisse.
- États : caisse fermée, chargement, résumé illisible, envois en échec, hors ligne, boutique neuve, premiers pas, e-mail à confirmer.
- Trois mises en page : téléphone, téléphone en paysage, tablette en deux colonnes.
- Aucun calcul modifié : dans `home_providers.dart`, seuls ont été supprimés les calculs que l'écran n'affiche plus.
- Captures dans [captures-p5](captures-p5/).

**Décision du 28 décembre 2026 : suivre la maquette.** Quatre informations quittent l'accueil : la marge en %, la répartition espèces / mobile money, les dernières ventes du propriétaire et du gérant sur téléphone (toujours sur tablette et dans l'Historique), le résumé de la journée d'hier. La marge du jour et le résumé d'hier ne sont plus affichés nulle part.

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| « Nouvelle vente » | Caissier seulement | Tout opérateur qui a le droit de vendre (maquette et D-11) |
| « Clôturer » et « Entrée / sortie » | Liens sur l'accueil | Dans « Ma caisse », en touchant le bloc ; un appui de plus |
| Caisse oubliée la veille | « Clôturer la caisse » | « Clôturer » reste direct sur l'accueil |
| Mobile money hors tiroir, dernier comptage | Dans le bloc caisse | Dans « Ma caisse » |
| Bénéfice, panier, montants des listes | Avec « FCFA » | Sans, comme la maquette ; l'unité reste lue par les lecteurs d'écran |
| Dernières ventes | Articles vendus | Heure et moyen de paiement |
| Boutique neuve | « 0 sur 3 » | « Remplissez votre boutique », avec l'import Excel qui existait déjà dans Stock |

**Ajouts par rapport aux maquettes**, pour ne pas tromper ni bloquer :

- « net de … remboursés » et « Bénéfice partiel » : sans eux, les montants seraient mal compris.
- Icône discrète quand des envois restent à faire en ligne (D-10) ; un appui donne leur nombre.
- Histogramme gardé hors ligne : les données sont sur le téléphone.
- Alertes de stock gardées pour le caissier, comme avant ; sa maquette ne les dessine pas.
- Touche de l'opérateur gardée sur un téléphone en paysage : sans elle, on ne pourrait pas verrouiller.

**Tests existants modifiés**, car ils décrivaient l'ancien écran : `home_page_layout`, `home_metrics` (part des espèces retirée), `cash_register_pages` (bloc caisse de l'accueil). Le test « propriétaire : pas de Nouvelle vente » est remplacé par « opérateur sans droit de vendre ». Tests ajoutés : `home_amounts` (montants par rôle, de la base locale à l'écran), 14 images de référence, texte à 200 % sur quatre tailles d'écran.

**Vérifié**

- 1 472 tests passent, analyse et mise en forme sans remarque.
- Même base locale dans l'ancien et le nouvel accueil : montants identiques pour le propriétaire, le gérant et le caissier.
- 220 captures comparées à celles de la P4 : hors de l'accueil, seul change « matin » / « après-midi » sur l'ouverture de caisse, selon l'heure du test.
- iPhone 18 Pro simulé (iOS 27), connexion simulée, vraie base locale remplie pour l'essai : un test d'interface Apple ouvre la caisse, passe par « Ma caisse », tourne le téléphone, change d'utilisateur, vérifie que le caissier ne voit que ses 2 ventes et aucun bénéfice, puis ouvre une vente. Le serveur n'a pas été utilisé.

**Non fait ou non vérifié**

- Toucher une barre pour lire son montant, filtres Jour / Semaine / Mois : F-02.
- Dessins des produits dans les alertes : A-05, P6a. L'icône de colis reste en attendant.
- Android, iPad et iPhone réels.

**Défaut déjà présent, non corrigé ici** : après une reconnexion, une boutique qui n'a encore jamais vendu voit l'accueil d'une boutique neuve le temps que ses produits se rechargent. Une seule vente suffit à l'éviter.

## P4 — 28 décembre 2026

**Fait**

- Déverrouillage en deux écrans : les profils, puis le PIN. L'app s'ouvre directement sur le PIN du dernier profil ; la flèche ou le retour du téléphone mène aux profils.
- Connexion, inscription en trois étapes, création du PIN, activation, mot de passe et PIN oubliés, nouveau mot de passe, boutique suspendue, mise à jour requise : style des maquettes, en clair et en sombre.
- `AuthScaffold` et `CodeEntryView` portent la mise en page commune ; `ProfileList` et `ProfileAvatar` remplacent `ProfileStrip`.
- Règles de connexion, blocage, limite de 7 jours et verrouillage automatique : aucun changement, ni dans `auth_providers.dart`, ni dans les dépôts.
- Captures dans [captures-p4](captures-p4/).

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Identifiants refusés | Message sous le mot de passe | Bandeau en tête |
| Connexion sans réseau | Rien avant l'essai | Bandeau « Pas de connexion internet » |
| « Continuer » (inscription, nouveau mot de passe) | Toujours actif | Inactif tant qu'une erreur est affichée |
| « J'ai déjà un compte » | Lien en bas | Retiré : la flèche ramène à la connexion |
| Tablette | Profils et clavier côte à côte | Deux écrans, comme la maquette |
| Pastilles de l'accueil, de l'équipe et de la passation | Deux lettres | Une lettre |
| Boutique suspendue | Adresse ou numéro sur le bouton | « Écrire au support » (ou « Appeler ») |
| Mise à jour requise | Dialogue sur l'app | Plein écran, l'app dessous reste inaccessible |
| Mot de passe oublié | Dialogue | Feuille, bloquée pendant l'envoi |

**Tests existants modifiés**, car ils décrivaient l'ancien écran unique ou d'anciens textes : `auth_pages_ux`, `auth_forgot_password`, `auth_registration_back`, `auth_store_suspended_page` ; `auth_brand_band` devient `core_app_logo`. Tests ajoutés : dernier profil direct, retour aux profils, code commencé effacé, activation étape par étape, boutique sans employé, « Continuer », et 20 images de référence.

**Vérifié**

- 1 442 tests passent, analyse sans remarque.
- 205 captures comparées à celles de la P3 : hors écrans d'entrée, seuls changent l'œil des mots de passe, les pastilles et l'heure affichée.
- 320 de large avec un texte à 200 %, sombre, tablette, téléphone en paysage : rien ne déborde.
- iPhone 18 Pro simulé (iOS 27), connexion simulée : un test d'interface Apple ouvre le dernier profil, change de profil, saisit une activation, provoque un blocage, tourne le téléphone, puis ouvre la connexion et « Mot de passe oublié » avec le clavier. Les vrais comptes et le serveur n'ont pas été utilisés.

**Non fait ou non vérifié**

- Écran de démarrage : la maquette le veut blanc avec le nom de l'app ; il reste brun. C'est une image native, à régénérer dans les dossiers Android et iOS. Android 12 et suivants n'acceptent qu'une icône, sans texte. Proposé en P13, avec les essais sur appareils.
- Android, iPad et iPhone réels.

**Défauts déjà présents, non corrigés ici**

- « Mettre à jour » ouvre le Play Store, même sur iPhone.
- Après un refus « internet requis », le clavier reste inactif même si le réseau revient, tant qu'on ne repasse pas par les profils. Une boutique sans employé doit relancer l'app ou utiliser « Code PIN oublié ? ».

## P3 — 28 décembre 2026

**Fait**

- La navigation change de forme avec la place : barre sous 600, rail de 600 à 1199, menu latéral à partir de 1200. Un téléphone Android en paysage a le rail, un iPhone garde sa barre, qu'iOS fait flotter.
- iPhone : vraie `UITabBar` (`ios/Runner/NativeTabBar.swift`), sans paquet ajouté. Repli : `useNativeTabBar` à `false`.
- Rotation : l'onglet, la saisie, le défilement et le panier sont gardés. La page reste à la même place dans l'arbre des widgets.
- Les cinq pages d'onglet laissent la place de la barre en bas de leur contenu.
- `SplitView` : liste et détail côte à côte. Première utilisatrice : la page Équipe, à l'aspect inchangé.
- Onglets, adresses, droits par rôle et verrouillage : inchangés.
- Captures dans [captures-p3](captures-p3/).

**Choix**

| Sujet | Choix |
|---|---|
| Rail en paysage sur téléphone | 84 de large et sans logo, comme la maquette, dès que la fenêtre fait moins de 480 de haut |
| Bas de la barre Android | 10 sous les onglets, ou la marge du système si elle est plus grande |
| Libellé trop large (320, texte à 200 %) | Il rétrécit, il n'est jamais coupé |
| Clavier ouvert sur tablette | Le rail ne change pas de forme |

**Vérifié**

- iPhone 18 Pro simulé (iOS 27) : cinq pages en portrait, paysage et sombre ; appuis réels sur les cinq onglets par un test d'interface Apple ; la feuille « Ajuster le stock » couvre la barre et la rend inaccessible.
- 1 417 tests passent, analyse sans remarque. Les 197 captures d'écran de la P2 sont inchangées, à l'heure affichée près.
- iPad Pro 11 simulé : cinq pages en portrait, clair et sombre.
- Android, tablette en paysage et menu latéral : tests et images seulement, aucun appareil Android disponible.
- Non vérifié : iPhone sous iOS 15 à 18, et cette version sur l'iPhone réel (seul le prototype y a été essayé).

**Défauts déjà présents, non corrigés ici**

| Défaut | Phase |
|---|---|
| Dans Vendre et Stock, la page ne sait pas que le clavier est ouvert : la barre du panier et « Nouveau produit » restent affichés pendant la recherche, alors que le code veut les masquer | P6a, P7 |
| Les textes de Flutter (calendrier, menus du système) sont en anglais : l'app ne charge pas `flutter_localizations` | À décider |
| Vendre en paysage sur téléphone : une seule rangée de produits visible, tant que le panier n'est pas à droite | P6a |

## P3 — prototype de la barre iPhone (A-03), 28 décembre 2026

Essai fait dans une copie jetable, sur iPhone 18 Pro simulé (iOS 27). Aucun code n'est dans le dépôt. [Captures](captures-p3/prototype-barre-iphone.png).

- **Principe** : une vraie `UITabBar`, écrite en Swift (environ 130 lignes), placée en bas de l'écran Flutter par une vue native. Aucun paquet ajouté. Les icônes et la police viennent des fichiers déjà embarqués par Flutter.
- **Rendu** : Liquid Glass dessiné par iOS, clair et sombre ; en paysage, iOS affiche seul la barre flottante.
- **Vérifié par un test d'interface Apple** : les cinq onglets répondent, leurs noms et leur état choisi sont exposés à l'accessibilité, et une feuille ouverte rend la barre inaccessible.
- **Piège trouvé et corrigé** : le reflet du verre dépasse la vue native d'un point et apparaissait en fin trait par-dessus les feuilles. La vue native est plus haute de 16 points et coupe ce qui dépasse.
- **Fluidité** : temps de dessin Flutter identiques avec et sans la barre (moins de 5 ms sur 99 % des images). Indicatif : simulateur, mode debug, et ces mesures ne comptent pas le travail d'iOS pour le verre.
- **Non vérifié** : iPhone réel, mode release, iOS 15 à 18. iOS 27 ignore `UIDesignRequiresCompatibility`, et aucun ancien simulateur n'est installé.

## P2 — 28 décembre 2026

**Fait**

- Une seule touche (`KeySurface`) pour les boutons, choix, filtres et − / + : repos, appui, choisie, inactive, en cours, danger.
- Choix et filtres en touches séparées, or pâle une fois choisies. `UnderlineTabs` devient `FilterKeys`.
- Champs, recherche, montants, lignes, états vides, chargements, dialogues : style des maquettes, signatures inchangées sauf `AppCard.elevated`, retiré (un seul usage).
- `NoticeBanner` pour les bandeaux, `showAppSheet` pour les 24 feuilles : collée en bas sur Android, flottante sur iPhone.
- Captures dans [captures-p2](captures-p2/).

**Contradictions des maquettes, et choix fait**

| Sujet | Maquettes | Choix |
|---|---|---|
| Rayon des bandeaux | 16 sur la planche des formes, 12 sur les écrans et la planche des composants | 12 ; 16 pour les grands blocs d'état |
| Relief des filtres | Bord de 3 dans la planche des formes, aucun sur les écrans | Aucun ; 3 pour − et + |
| Rayon iPhone | 30 sur la planche, 34 pour les feuilles des écrans | Feuille 34, dialogue 30 |

**Autres choix**

- Un libellé trop long passe sur deux lignes au lieu d'être coupé. Conséquence provisoire : « Encaisser · 4 000 FCFA » tient sur deux lignes dans la barre du panier, jusqu'à P6 (la maquette n'écrit que « Encaisser »).
- Le voile des feuilles couvre la barre d'onglets, comme dans les maquettes. Un test vérifie qu'un verrouillage ferme la feuille ouverte.
- Le message de synchronisation passe de « Hors ligne », « Synchro… » et « Non envoyé » à « Pas de réseau », « Envoi en cours… » et « Envoi échoué » (planche des messages). Les autres textes « Hors ligne » changent avec leur écran.
- Croix « Fermer » et titres des feuilles : avec chaque écran.
- `ViewModeSwitch` (grille ou liste), prévu en P2 ou P6 : reporté en P6, avec l'écran qui l'utilise.

**Tests existants modifiés**, car ils décrivaient l'ancien style : `core_confirm_dialog` (hauteur 48 → 52), `core_app_thumbnail` et `core_dark_mode_contrast` (styles), `returns_pages` et `cash_register_count_form` (icône et touche −), `auth_forgot_password` (type du bouton « Annuler »), `home_page_layout` (« Envoi échoué »), `cash_register_pages` (titre et message du bandeau séparés). `returns_pages`, `cash_register_count_form`, `cash_register_pages` et `sales_new_sale_page` cherchent aussi « FCFA » avec une espace insécable dans les boutons.

**Tests** : 1 376 réussis, aucun échec (1 316 après P1). Analyse sans remarque. Rien ne déborde à 320 de large avec un texte à 200 % sur les composants.

**Simulateur** : composants affichés sur un iPhone 18 Pro simulé (iOS 27), en clair et en sombre, par une page d'essai temporaire absente du dépôt. Les écrans complets n'y ont pas été parcourus.

**Non vérifié** : Android et appareils réels (aucun disponible), fluidité (mode profil sur appareil), vibration, lecteur d'écran.

**Outil** : avec Xcode 27, `flutter build ios --simulator` échoue (« does not contain architectures ») ; `flutter run -d <simulateur>` fonctionne.

## P1 — 28 décembre 2026

**Fait**

- Police Archivo variable, une seule famille ; Inter retirée. Les graisses forcées à la main passent par `AppTypography.weight`.
- Nouvelles couleurs en clair et en sombre ; `textDisabled` supprimé.
- Relief des touches (`KeyDecoration`), nouvelles durées et `AppMotion`.
- 50 icônes Phosphor et 5 versions pleines (`AppIcons`) ; aucune icône d'écran remplacée.
- Images de référence, [ADR-0013](../../adr/0013-design-system-les-touches.md), captures dans [captures-p1](captures-p1/).

**Tests** : 1 316 réussis, aucun échec (1 207 avant). Les tests existants n'ont pas été modifiés ; deux fichiers ont reçu des cas en plus (contraste, confirmation de vente). Analyse sans remarque.

**Taille de l'app** : 28,70 Mo avant, 28,74 Mo après (+41 Ko), en Android arm64, mode release, variante de développement. Archivo fait gagner 336 Ko sur Inter. Les deux polices Phosphor en ajoutent 376, car elles sont encore entières : Flutter ne retire les icônes inutilisées que d'une police dont l'app utilise au moins une icône, ce qui commence en P2 ou P3. À remesurer à ce moment-là.

**Défauts trouvés et corrigés**

- « À rendre au client » était coupé pour une grosse somme avec la nouvelle police : le montant se réduit. Même protection pour le solde de caisse et l'état « En ligne » du déverrouillage.
- En sombre, la couleur d'action est trop foncée pour un texte ou un trait : ces usages passent à `actionText` ou `selectedBorder`, jour courant du calendrier compris.
- Scanner de produit en sombre : la consigne s'affichait en brun très foncé sur la caméra. **Défaut d'avant la refonte**, corrigé au passage.

**Écarts avec le plan**

- `figureHero` = 40 (la taille courante des maquettes) et `figureDisplay` = 52 pour l'Accueil, au lieu de 52 partout.
- Hauteurs des boutons et des champs reportées en P2 : elles changent avec les composants, et un test existant les fixe.
- `heading` (titre d'état vide) inchangé jusqu'à P2.

**Coupures de texte déjà présentes avant P1**, à traiter avec leur écran : « Mobile mo… » et « Touchez pour m… » à l'encaissement (P6b), « Propriétai-re » au déverrouillage (P4), « Vente n° 1… » (P8), « En attente d'… » dans l'équipe (P10).

**Non vérifié**

- Aucun essai sur simulateur ni appareil : les captures viennent des tests, avec les vraies polices.
- Fluidité actuelle non mesurée, alors qu'elle était prévue ici : le mode profil demande un appareil réel.

## P0 — 27 décembre 2026

**Fait**

- Dépôt analysé sur `origin/main` 556f74e, dans un dossier séparé.
- 240 maquettes et 10 planches du design définitif récupérées et comparées à la version publiée ; chaque maquette est rattachée à un écran du code.
- 50 décisions relues et confrontées aux maquettes et au code.
- Tests et analyse lancés ; captures de l'interface actuelle préparées.
- Faisabilité vérifiée dans un projet jetable : Archivo variable, polices Phosphor embarquées, `showcaseview`.

**Non fait, et pourquoi**

- Prototype de la barre native iPhone : c'est du code applicatif, prévu au début de P3.
- Captures Android et sur appareils réels : aucun appareil disponible.
- Mesure de la fluidité actuelle : à faire en P1, en mode profil, avant tout changement.

**État Git constaté**

- Dossier habituel sur `marketing/tutoriel-video`, avec des modifications non enregistrées (5 fichiers supprimés, `UX-AUDIT-TUTORIEL.md` modifié, 2 fichiers non suivis). **Rien n'y a été touché.** Les trois documents UX y sont identiques à ceux d'`origin/main`.
- `main` local en retard de 21 commits sur `origin/main` ; 4 remises de côté conservées.
- `origin/feature/home-showcase-tour` : ébauche de visite guidée, jamais fusionnée.

**Aucune modification** du code, des dépendances, de la configuration, des migrations ou du backend.

## Modèle de compte rendu pour les phases suivantes

Avant : objectif, fonctionnement actuel, ce qui change, fichiers, choix techniques, risques.
Après : résumé, fichiers, décisions, tests et résultats, captures avant et après, points à savoir expliquer en entretien, limites.
