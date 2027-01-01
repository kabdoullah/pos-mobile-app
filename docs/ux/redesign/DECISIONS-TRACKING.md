# Suivi des 50 décisions

Statuts utilisés : À faire, En cours, Implémenté, Testé, Validé, Bloqué.
**Bloqué** = attend un arbitrage (`A-xx`), ou une fonction sans maquette (`F-xx`) ou un changement de données ou de serveur (`B-xx`), décrits dans le [plan](IMPLEMENTATION-PLAN.md#6-arbitrages).

Quand une décision et la maquette publiée diffèrent, la partie dessinée est « À faire » et le reste est renvoyé à sa fiche.

| ID | Décision | Écrans | Phase | Statut | Tests | Validation visuelle |
|---|---|---|---|---|---|---|
| D-01 | Palette cacao et or ambré | Tous | P1 | **Validé** | Contraste, images | Validée le 28/12 |
| D-02 | Police : **Archivo** (remplace Manrope, ton choix du 27/12) | Tous | P1 | **Validé** | Styles, images | Validée le 28/12 |
| D-03 | Cinq onglets, Android et iPhone | Navigation | P3 | **Validé** (A-03 : vraie barre d'iOS) | Onglets, accessibilité, images | Validée le 28/12 |
| D-04 | Boutons avec relief | Tous | P1, P2 | **Testé** : tous les boutons partagés ; les boutons Material bruts suivent avec leur écran | États, double appui | Composants validés le 28/12 |
| D-05 | Grille par défaut, 2 colonnes, choix gardé | Vendre | P6a | **Testé** (A-08 : grille pour qui n'a jamais choisi) | Préférence, colonnes, position gardée | En attente |
| D-06 | Illustrations des produits | Vendre, Stock | P6a, P7 | **Testé** (A-05 : photo, dessin selon le nom, initiales) | Mots reconnus, initiales | En attente |
| D-07 | Panier fixe ; dépliable | Vendre | P6a | **Testé** pour la barre et le panneau de droite ; dépliage : F-01 | Panier, rotation, stock | En attente |
| D-08 | Encaissement adaptatif | Encaisser | P6b | **Testé** : page, deux colonnes en paysage, panneau sur tablette | Montants, panneau, rotation, double appui | En attente |
| D-09 | Confirmation de vente | Vente enregistrée | P6b | **Testé** (A-07 : plein écran, « Nouvelle vente » en principal) | Ordre des actions, impression, hors ligne, Retour | En attente |
| D-10 | Indicateur de synchronisation | Accueil, Paramètres | P2, P5, P11 | **Fait** : composant en P2 ; accueil en P5 (icône et nombre, bandeaux) ; page de détail en P11, par type d’opération | Six états | En attente |
| D-11 | Accueil selon la situation et le rôle | Accueil | P5 | **Validé** | Rôles, états | Validée le 28/12 |
| D-12 | Graphique interactif | Accueil | P5 | **Validé** pour l'histogramme et son animation ; toucher et filtres : F-02 | Données horaires | Validée le 28/12 |
| D-13 | Visites guidées | Tous les modules | P12 | **Validé** (A-04 : bulle de l'app, sans dépendance ; A-06 : « Premiers pas », Bienvenue et tutoriel retirés) | Déclenchement, relance, droits, tailles, lecteur d'écran | Validée le 01/01 |
| D-14 | Création d'un produit | Nouveau produit | P7 | **Testé** (photo comprise) | Champs, marge | En attente |
| D-15 | Doublons | Nouveau produit | P7 | **Testé** pour 2 actions ; 3ᵉ : F-03 | Doublon | En attente |
| D-16 | Ajustement du stock | Ajuster | P7 | **Testé** pour entrée et sortie ; inventaire : F-04 | Calcul du stock | En attente |
| D-17 | Catégories accessibles | Stock, Vendre | P7 | **Testé** | Accès, création rapide | En attente |
| D-18 | Alertes de stock | Stock, Accueil | P5, P7 | **Testé** : accueil en P5, filtres et ordre en P7 | Compteurs, filtres | En attente |
| D-19 | Recherche et filtres | Historique, Stock | P7, P8 | **Testé** : Stock en P7, Historique en P8 | Remise à zéro, retour | En attente |
| D-20 | Bouton « Retourner des articles » | Détail d'une vente | P8 | **Testé** : fixé en bas (A-11) | Visible à 360 × 640 | En attente |
| D-21 | Retour en deux étapes | Retour | P8 | **Testé** | Parcours complet | En attente |
| D-22 | Ouverture de caisse | Ouvrir la caisse | P9 | **Testé** | Droits Starter | En attente |
| D-23 | Clôture en deux étapes | Clôturer | P9 | **Testé** | Aveugle, écart | En attente |
| D-24 | Phrases des écarts | Clôturer | P9 | **Testé** | Manque, surplus, juste | En attente |
| D-25 | Rapport de clôture | Caisse clôturée | P9 | **Testé** pour le résumé ; impression : F-05, non faite | Résumé | En attente |
| D-26 | Paramètres organisés | Paramètres | P11 | **Fait** selon la maquette ; recherche et 9 sections : F-06 | Visibilité par rôle | En attente |
| D-27 | Assistant Bluetooth | Imprimante | P11 | **Fait** ; vraie imprimante : non testée | Autorisation, échec | En attente |
| D-28 | Fonctions Starter et Business | Feuille de formule | P11 | **Fait** | Droits et rôles | En attente |
| D-29 | Écran des abonnements | Mon abonnement | P11 | **Fait** selon la maquette ; le reste : F-07, B-04 | Statuts | En attente |
| D-30 | Rappels d'expiration | Accueil | Hors refonte | **Bloqué** (F-07) | — | En attente |
| D-31 | Thèmes clair, sombre, système | Tous | P1 | **Validé**. Mécanisme déjà présent, couleurs changées | Démarrage, contraste | Validée le 28/12 |
| D-32 | Animations | Tous | P1, P2, puis chaque écran | **En cours** : touches, feuilles et chargements en P2 ; le reste avec chaque écran | Animations réduites | En attente |
| D-33 | Navigation adaptative | Navigation | P3 | **Validé** | 599/600, 1199/1200, rotation, texte à 200 % | Validée le 28/12 |
| D-34 | Dispositions tablette | Huit écrans | P3, P5 à P11 | **Fait** : Vendre, Encaisser, Stock, Historique, Caisse, Équipe et Paramètres | Portrait, paysage, rotation | En attente |
| D-35 | Choix du profil | Profils | P4 | **Validé** (A-12 : deux écrans, dernier profil ouvert directement) ; recherche : F-08 | Retour aux profils, dernier profil, images | Validée le 28/12 |
| D-36 | Saisie du PIN | PIN | P4 | **Validé** | Tentatives, blocage, images | Validée le 28/12 |
| D-37 | Passation facultative | Passation | P9 | **Testé** | Trois actions | En attente |
| D-38 | Gestion de l'équipe | Équipe | P10 | **Testé** | Recherche, filtres | Validée le 29/12 |
| D-39 | Fiche employé | Fiche employé | P10 | **Testé** ; onglets : F-09, B-06 | Droits | Validée le 29/12 |
| D-40 | Journal d'activité | Activité | P10 | **Testé** ; ouvert sur aujourd'hui ; appareil et recherche : B-05 | Filtres | Validée le 29/12 |
| D-41 | Appareils | Appareils | P10 | **Testé** ; version de l'app gardée ; dernier opérateur : B-06 | Révocation | Validée le 29/12 |
| D-42 | Opérations à vérifier | À vérifier | P10 | **Testé** pour l'écran ; alerte d'accueil : F-10 | Motif, employé | Validée le 29/12 |
| D-43 | États vides | Tous | P2, puis chaque écran | **En cours** : composant refait en P2 ; textes et actions avec chaque écran | Action selon le rôle | En attente |
| D-44 | Chargements | Tous | P2, puis chaque écran | **En cours** : respiration en P2 ; formes de contenu avec chaque écran | Données gardées | En attente |
| D-45 | Messages contextuels | Tous | P2, puis chaque écran | **En cours** : `NoticeBanner` en P2 ; le choix du message avec chaque écran | Bon composant | En attente |
| D-46 | Accessibilité | Tous | Chaque phase | **À faire** | 320 de large, texte à 200 % | En attente |
| D-47 | Montants complets | Tous | P2 | **Testé** : composant refait en P2 ; à revérifier sur chaque écran | 9 chiffres | Composants validés le 28/12 |
| D-48 | Clavier 00 et 000 | Encaisser, Caisse | Hors refonte | **Bloqué** (F-11) | — | En attente |
| D-49 | Inscription en 3 étapes | Inscription | P4 | **Validé** | Reprise, retour, images | Validée le 28/12 |
| D-50 | Reçus avec aperçu | Reçus | P11 | **Fait** selon la maquette ; PDF et 58 mm : F-12 | Aperçu | En attente |

**Bilan au 27 décembre 2026** : 41 à faire, 9 bloquées, 0 implémentée, 0 validée.
