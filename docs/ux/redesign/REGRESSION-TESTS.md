# Tests de non-régression

## 1. Point de départ

Mesuré le 27 décembre 2026 sur `origin/main` 556f74e, Flutter 3.44.0, macOS.

| Contrôle | Résultat |
|---|---|
| `flutter analyze --fatal-infos` | Aucun problème, 13 s |
| `flutter test --no-pub` | **1 207 réussis, 0 échec**, 2 min 33 s |
| Images de référence (golden) | Aucune |
| Tests d'intégration | Aucun |

Un premier lancement avait échoué avant le démarrage des tests, parce que j'avais lancé l'analyse et les tests en même temps. Relancés seuls, ils passent tous.

Des traces d'erreur s'affichent pendant les tests (réseau absent, stockage non branché) : elles sont voulues par les scénarios d'échec.

## 2. Captures de l'interface actuelle

| Support | Source | Fiabilité |
|---|---|---|
| iPhone, clair et sombre | `captures-avant/` (retiré du dépôt, commit `f8df662`) : 6 planches, 43 écrans | Rendu des vrais écrans 1.9.0 avec les données des tests, hors simulateur : ni barre d'état, ni barre d'onglets |
| iPad 13" en portrait | `store-assets/screenshots/ios/ipad-13/brutes/` | Vraies captures de la 1.9.0 |
| iPhone, App Store | `store-assets/screenshots/ios/` | Version 1.7.0 : dépassées, à ne pas utiliser |
| Android | Aucune | Aucun appareil Android disponible pendant la P0 |

L'app installée sur le simulateur (1.8.1) n'a pas été ouverte ni remplacée : elle peut contenir tes données de test.

Limites des planches : certains écrans sont pris en fin de scénario (page défilée, dialogue ouvert), et l'aperçu du reçu y apparaît en rectangles, faute de police à chasse fixe.

## 3. Règles métier à protéger

Chaque règle est rejouée à la fin des phases indiquées. La colonne « Tests actuels » cite des fichiers de `test/` à garder verts.

| N° | Règle | Tests actuels | Phases |
|---|---|---|---|
| R-01 | Une vente validée est enregistrée, même sans réseau | `create_sale_usecase_test`, `sync_push_sales_test` | P6b |
| R-02 | Un double appui ne crée qu'une vente | `sales_sale_submission_test`, `sales_checkout_view_test`, `sales_checkout_back_test`, `sales_side_panel_test` | P2, P6b |
| R-03 | On ne vend pas au-delà du stock | `sales_new_sale_page_test` (tuile, panneau), `sales_scanner_page_test` | P6a |
| R-04 | Le panier survit à une caisse fermée, à la rotation, au changement d'onglet | `sales_new_sale_page_test` (rotation comprise), `core_main_shell_test` | P3, P6 |
| R-05 | Total, remises, monnaie et part mobile money exacts | `sales_checkout_test`, `sales_money_test`, `sales_discount_margin_test` | P6b |
| R-06 | Le numéro du reçu vient du serveur | `sales_confirmation_status_test`, `sales_confirmation_view_test`, `sales_receipt_text_test` | P6b, P8 |
| R-07 | Un retour ne dépasse pas la quantité vendue, et ne change pas la vente | `returns_pages_test`, `history_pages_test`, `returns_refund_calculator_test` | P8 |
| R-08 | Un remboursement en espèces exige une caisse ouverte | `returns_pages_test`, `history_pages_test` | P8 |
| R-09 | Le montant attendu reste caché avant le comptage | `cash_flow_test` : cinq tailles d'écran, tablette comprise, et les deux façons de compter ; `cash_register_pages_test` | P9 |
| R-10 | Un écart exige une explication | `cash_flow_test`, `cash_register_pages_test` | P9 |
| R-11 | La passation est facultative | `cash_register_handover_test`, `cash_flow_test` | P9 |
| R-12 | Le comptage par billets et pièces est compris dans Starter | `subscription_entitlements_test`, `cash_register_count_form_test`, `cash_flow_test` | P9, P11 |
| R-13 | Un caissier ne voit que ses ventes du jour | `sales_cashier_scope_test`, `home_amounts_test`, `history_pages_test` | P5, P8 |
| R-14 | Un caissier ne voit ni prix d'achat ni marge | Vente : `history_pages_test` ; fiche produit : `inventory_product_permissions_test` | P7, P8 |
| R-15 | Pages protégées inaccessibles sans permission | `auth_permissions_test`, `team_flows_test` | P3, P10 |
| R-16 | PIN : tentatives, blocage, 7 jours hors ligne | `auth_pages_ux_test`, `auth_pin_lockout_schedule_test`, `auth_session_lock_test`, `auth_entry_golden_test` | P4 |
| R-17 | Pas de déconnexion caisse ouverte ni opérations non envoyées perdues | `cash_register_guards_test`, `settings_page_test`, `settings_sync_result_test` | P9, P11 |
| R-18 | Un téléphone ne quitte pas la boutique avec des ventes non envoyées | `devices_page_test`, `team_flows_test` | P10 |
| R-19 | L'historique est limité à 30 jours en Découverte | `subscription_entitlements_test` | P8, P11 |
| R-20 | Un double appui ne crée qu'un produit ; une photo qui échoue ne le perd pas | `catalog_product_photo_test` | P7 |
| R-21 | Modifier un produit ne change jamais son stock | `catalog_product_form_save_test` | P7 |
| R-24 | Les formules et les prix viennent du serveur | `subscription_repository_test`, `subscription_pages_test` | P11 |
| R-25 | Reçu imprimé et reçu texte identiques | `printing_return_receipt_test`, `sales_receipt_text_test` | P6b, P8 |
| R-22 | Une visite guidée ne s'ouvre jamais pendant une vente, ni par-dessus une feuille, un clavier ou une passation ; un double appui ne touche pas l'écran dessous | `onboarding_tour_test` | P12 |
| R-23 | Une visite ne montre que ce que la personne a le droit de faire | `home_golden_test`, `inventory_golden_test`, `history_golden_test` | P12 |
| R-26 | Une vente « Les deux » se partage entre espèces et mobile money dans les totaux du jour | `sales_today_payment_split_test`, `daily_journey_test` | P13 |
| R-27 | Une ligne touchable s'annonce comme un bouton | `tappable_rows_semantics_test` | P13 |
| R-28 | Android : l'app se voit derrière la zone des gestes, jamais de bande noire | `system_bars_test` | P13 |
| R-29 | Un employé activé revient avec son PIN : son code déjà utilisé n'est plus redemandé | `members_repository_test`, `auth_status_transitions_test` | P13 |
| R-30 | Les mouvements de stock ne sont ni proposés ni demandés sans le droit d'ajuster | `inventory_product_permissions_test`, `inventory_pages_layout_test`, `auth_permissions_test` | P13 |
| R-31 | Le clavier du code reste en bas d'un téléphone haut ; un message ne le déplace pas | `code_entry_layout_test` | P13 |

## 4. Matrice d'affichage

| Axe | Valeurs |
|---|---|
| Largeurs | 320, 360, 390, 430, 600, 768, 1024, 1280 |
| Orientation | Portrait et paysage |
| Thème | Clair et sombre |
| Texte | 100 %, 130 %, 200 % |
| Contenu | Nom de 60 caractères ; 999 999 999 FCFA ; 1 000 produits ; liste vide |
| Réseau | Présent, lent, absent, serveur inaccessible |
| Rôle | Propriétaire, gérant, caissier |
| Formule | Découverte, Starter, Business |

Tout croiser ferait des milliers d'images. Règle retenue : images en 360, 390, 768 et 1024, dans les deux thèmes ; pour le reste, des tests qui vérifient l'absence de débordement et la présence des commandes.

## 5. Parcours à rejouer à la main

1. Première installation : inscription, boutique, PIN, premier produit, ouverture, première vente.
2. Journée type : ouverture, 5 ventes (espèces, mobile money, mixte, avec remise), sortie d'espèces, retour, clôture avec écart.
3. Mode avion : 3 ventes, un retour de réseau, vérification de la synchronisation et des numéros.
4. Téléphone partagé : le propriétaire ouvre, un caissier vend, passation, clôture.
5. Rotation au milieu d'un encaissement, puis validation.
6. Mise à jour depuis la 1.9.0 avec des ventes non envoyées.

**Moyens disponibles** : simulateurs iPhone et iPad. **À fournir** : un téléphone Android, une imprimante Bluetooth, de préférence un vrai iPhone. Sans eux, les points concernés seront notés « non testé ». Les parcours utilisent le serveur de test, jamais la production.

## 6. Tests lancés par phase

- Pendant le travail : les fichiers du module, en quelques secondes.
- En fin de phase : analyse, puis suite complète découpée en lots indépendants.
- P13 : `integration_test/daily_journey_test.dart` joue le parcours 2 en entier, sur simulateur ou téléphone : vrais écrans, vraie base, vraie synchronisation, faux serveur. `flutter test integration_test/daily_journey_test.dart -d <appareil>`
