# Correspondance écrans maquette ↔ code

240 maquettes, toutes rattachées à une ligne ci-dessous (couverture contrôlée par script). Les noms sont ceux des fichiers du design, sans le préfixe `M-`. Les chemins partent de `lib/features/`.

**Nature de l'écart** — une ligne peut en cumuler plusieurs :
**1** purement visuel · **2** ergonomique, sans changement métier · **3** nouvelle fonctionnalité · **4** évolution backend · **5** décision humaine (renvoi aux arbitrages `A-xx` du [plan](IMPLEMENTATION-PLAN.md#6-arbitrages)).

**Risque** : ce qui peut casser pour un commerçant si l'écran est mal repris.

## Démarrage et connexion (P4)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Demarrage` | `/splash` | auth/…/splash_page | 1 | Faible | P4 |
| `Connexion`, `Connexion-Erreur`, `Connexion-Expiree`, `Connexion-Hors-Ligne` | `/email-login` | auth/…/phone_login_page, widgets/auth_layout | 1 | Élevé : accès à l'app | P4 |
| `Mot-De-Passe`, `Nouveau-Mot-De-Passe` | feuille, `/reset-password` | forgot_password_sheet, reset_password_page | 1, 2 : le dialogue devient une feuille | Moyen : lien reçu par e-mail | P4 |
| `Inscription`, `Inscription-Boutique`, `Inscription-Pin`, `Inscription-Quitter` | `/register`, `/store-setup`, `/pin-setup` | register_page, store_setup_page, pin_setup_page, registration_stepper, registration_exit | 1. Les 3 étapes et la reprise existent (D-49) | Élevé : reprise d'une inscription interrompue | P4 |
| `Profils`, `Pin`, `Pin-Erreur`, `Pin-Bloque`, `Pin-Oublie`, `Pin-Sombre` | `/pin-login` | operator_unlock_page, profile_list, profile_avatar, pin_entry_panel, pin_numpad, code_entry_panel, forgot_pin_sheet | 1, 5 : deux écrans au lieu d'un (A-12) | Élevé : verrouillage, tentatives | P4 |
| `Activation` | `/pin-login` | activation_panel | 1 | Élevé : première connexion d'un employé | P4 |
| `Boutique-Suspendue` | `/store-suspended` | store_suspended_page, support_contact_buttons | 1 | Faible | P4 |
| `Mise-A-Jour` | sans route | app_update/widgets/update_required_gate | 1 | Moyen : mise à jour forcée | P4 |
| `Bienvenue`, `Tutoriel-1`, `Tutoriel-2`, `Tutoriel-3`, `Tutoriel-4` | supprimés | remplacés par les visites guidées | Retirés en P12 (D-13, A-06) | Faible | P4, P12 |

## Accueil (P5)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Accueil`, `Accueil-Sombre`, `Accueil-Chargement`, `Accueil-Erreur`, `Role-Gerant-Accueil` | `/home` | home/…/home_page, today_summary, hourly_bars, cash_box, low_stock_section, recent_sales_section | 1, 2 : un seul grand montant, histogramme horaire conservé | Moyen : exactitude des montants | P5 |
| `Accueil-Caissier` | `/home` | home_page, today_summary | 1 | Élevé : le caissier ne voit que ses ventes | P5 |
| `Accueil-Ferme` | `/home` | home_page, `showOpenCashSession` | 1 | Moyen | P5 |
| `Accueil-Hors-Ligne`, `Accueil-Hors-Ligne-Sombre` | `/home` | home_page | 1, 2 : un bandeau remplace la pastille | Moyen | P5 |
| `Accueil-Nouveau`, `Accueil-Premiers-Pas` | `/home` | new_store_view | « Premiers pas » retirés en P12 (A-06) ; la boutique sans produit garde son accueil | Faible | P5, P12 |
| `Accueil-Email` | `/home` | account_email_banner | 1 | Faible | P5 |
| `Utilisateur-Menu` | menu de l'opérateur | operator_chip | 1 | Moyen : verrouillage | P5 |

## Vendre (P6)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Vendre-Grille`, `Vendre-Grille-Sombre`, `Vendre-Liste`, `Vendre-Liste-Sombre`, `Vendre-Noms-Longs` | `/sales/new` | sales/…/new_sale_page, product_browser, sale_catalog_view, sale_product_tile, sale_product_row, sale_layout_toggle, sale_cart_bar ; catalog/…/product_pictogram ; core/storage/sale_catalog_layout_storage | Fait en P6a | **Critique** : ajout, quantités, stock | P6 |
| `Vendre-Chargement`, `Vendre-Vide`, `Vendre-Recherche-Vide`, `Role-Caissier-Recherche` | `/sales/new` | product_browser, product_search_results | Fait en P6a | Moyen | P6 |
| `Vendre-Caisse-Fermee` | `/sales/new` | new_sale_page | Fait en P6a | Élevé : panier gardé | P6 |
| `Vendre-Quantite`, `Vendre-Stock-Insuffisant` | feuille, message | quantity_sheet, sale_toast | Fait en P6a, raccourcis gardés | Élevé : limite du stock | P6 |
| `Vendre-Scanner`, `Vendre-Camera-Bloquee` | `/sales/scan` | sale_scanner_page, sale_scanner_panel, sale_cart_bar | Fait en P6a | Moyen : caméra réelle à tester | P6 |

Le panier dépliable sans quitter le catalogue (D-07) n'est dessiné que sur tablette : A-10.

## Encaisser (P6)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Encaisser-Especes`, `Encaisser-Especes-Sombre`, `Encaisser-Manque`, `Encaisser-Mobile`, `Encaisser-Mixte` | `/sales/checkout` | sale_checkout_page, sale_checkout_view, checkout_header, checkout_summary, sale_payment_section, payment_method_selector, cash_payment_panel, mixed_payment_panel, amount_input | 1, 2 : articles repliés en une ligne « Modifier » | **Critique** : montants, double validation | P6 |
| `Encaisser-Remise`, `Encaisser-Vider`, `Encaisser-Caisse-Fermee` | feuille, dialogue | discount_sheet, cart_actions, sale_checkout_view | 1 | Élevé | P6 |
| `Vente-Reussie`, `Vente-Reussie-Sombre`, `Vente-Hors-Ligne`, `Vente-Non-Imprimee` | `/sales/checkout`, à la place d'Encaisser | sale_confirmation_view, confirmation_header, confirmation_ticket | 1, 2, 5 : plein écran (A-07) | **Critique** : retour arrière, numéro du reçu | P6 |
| `Vente-WhatsApp` | feuille | whatsapp_receipt_sheet | 1 | Moyen | P6 |

## Stock et produits (P7)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Stock`, `Stock-Sombre`, `Stock-Filtre-Vide`, `Stock-Vide`, `Stock-Erreur`, `Role-Caissier-Stock`, `Role-Caissier-Stock-Vide` | `/stock` | inventory/…/stock_overview_page, stock_header, stock_product_list, stock_product_tile | 1, 2 : « Catégories » sort du menu ⋮ (UX-06) | Moyen | P7 |
| `Stock-Fiche`, `Stock-Fiche-Hors-Ligne`, `Produit-Photo` | `/catalog/:id` | product_detail_page, product_detail_view, stock_level_banner | 1 | Moyen | P7 |
| `Stock-Fiche-Caissier` | `/catalog/:id` | product_detail_page | 3 : masquer prix d'achat et marge au caissier (déjà décidé, B-01) | Élevé : donnée confidentielle | P7 |
| `Stock-Ajuster`, `Stock-Ajuster-Sombre` | feuille | stock_adjustment_sheet | 1. L'inventaire physique (D-16) n'est pas dessiné (A-10) | Élevé : stock réel | P7 |
| `Stock-Mouvements`, `Stock-Mouvements-Hors-Ligne` | `/stock/movements`, `/catalog/:id/movements` | stock_history_page, stock_movement_tile | 1 | Faible | P7 |
| `Stock-Nouveau`, `Stock-Nouveau-Erreur`, `Produit-Modifier`, `Produit-Supprimer` | `/catalog/new`, `/catalog/:id/edit` | catalog/…/product_form, product_form_parts, category_picker, category_choice | 1, 2 : champs facultatifs regroupés | Élevé : prix | P7 |
| `Stock-Doublon` | dialogue | product_form_page | 1. La 3ᵉ action de D-15 n'est pas dessinée (A-10) | Moyen | P7 |
| `Stock-Categories`, `Stock-Categories-Vide`, `Stock-Categorie-Modifier`, `Stock-Categorie-Supprimer` | `/categories` | categories_page, category_sheet, category_filter_sheet | 1 | Faible | P7 |
| `Stock-Importer`, `Stock-Import-Resultat` | `/catalog/import` | product_import_page | 1 | Moyen : doublons à la réimportation | P7 |

## Historique et retours (P8)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Historique`, `Historique-Sombre`, `Historique-Vide`, `Historique-Erreur`, `Historique-Hors-Ligne`, `Historique-Periode`, `Role-Caissier-Historique` | `/sales/history` | sales_history_page, date_range_filter_sheet | 1 | Élevé : portée du caissier, 30 jours en Découverte | P8 |
| `Vente-Detail`, `Role-Caissier-Vente` | `/sales/:id` | sale_detail_page, sale_detail_view, returns/…/sale_returns_section | 1, 2 : retour toujours visible ; 4 : « Espèces reçues » et « Rendu » ne sont pas enregistrés, donc remplacés par le moyen de paiement (A-09, B-02) ; bouton fixé en bas (A-11) | Élevé | P8 |
| `Retour-Articles`, `Retour-Remboursement`, `Retour-Confirmer`, `Retour-Enregistre` | `/sales/:id/return` | sale_return_page, sale_return_view, return_quantities_step, return_refund_step, return_confirmation_sheet, return_success_view | 1. Les 2 étapes existent (D-21) | **Critique** : argent et stock | P8 |

## Caisse (P9)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Caisse`, `Caisse-Fermee`, `Role-Caissier-Caisse` | `/cash` | cash_register/…/cash_register_page, cash_calculation, cash_movement_tile, cash_session_row | 1 | Élevé | P9 |
| `Caisse-Ouvrir` | `showOpenCashSession`, sans route | open_cash_session_page, cash_count_form | 1 : pas de menu à gauche sur tablette, il perdrait la vente ou le retour en cours | Élevé | P9 |
| `Caisse-Compter`, `Caisse-Ecart`, `Caisse-Ecart-Sombre`, `Caisse-Equilibree`, `Caisse-Confirmer`, `Caisse-Cloturee` | `/cash/close` | close_cash_session_page, cash_count_form, discrepancy | 1, 2 : phrases des écarts (D-24) ; « Caisse clôturée » créé, avec les chiffres du jour | **Critique** : comptage à l'aveugle, explication obligatoire | P9 |
| `Caisse-Sortie`, `Caisse-Sortie-Erreur` | feuille | cash_movement_sheet | 1 | Élevé | P9 |
| `Caisse-Historique`, `Caisse-Session`, `Caisse-A-Completer` | `/cash/history`, `/cash/sessions/:id` | cash_session_history_page, cash_session_detail_page, cash_session_row | 1 ; 4 : le montant du serveur après un refus n'est pas enregistré sur le téléphone ; la personne qui a clôturé est en base, mais aucun écran ne la lit encore | Moyen | P9 |
| `Caisse-Passation` | feuille | handover_sheet, handover_option | 1 : montant du tiroir caché, pour garder le comptage à l'aveugle | Élevé : doit rester facultative | P9 |

## Équipe, activité, appareils (P10)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Equipe` | `/settings/team` | members/…/team_page, member_row, team_shortcuts | Fait en P10 | Moyen | P10 |
| `Equipe-Fiche`, `Equipe-Modifier`, `Equipe-Desactiver` | `/settings/team/member` | member_detail_view, member_form_sheet, deactivate_member_dialog | Fait en P10. Les 3 onglets de D-39 ne sont pas dessinés (A-10) | Élevé : droits | P10 |
| `Equipe-Ajouter`, `Equipe-Code` | feuilles | member_form_sheet, activation_code_sheet | Fait en P10 | Élevé : code montré une fois | P10 |
| `Activite`, `Activite-Hors-Ligne` | `/settings/activity` | activity/…/activity_page, activity_row, member_choice_sheet | Fait en P10. Recherche et filtre par appareil (D-40) non dessinés | Faible | P10 |
| `Operations-A-Verifier`, `Operations-Verifiees` | `/settings/to-review` | operations_to_review_page | Fait en P10 | Moyen | P10 |
| `Refusees` | `/settings/rejected` | settings/…/rejected_operations_page | Fait en P10 | Moyen | P10 |
| `Appareils`, `Appareil-Retirer`, `Appareil-Revoquer` | `/settings/devices` | devices_page, step_up_sheet | Fait en P10 | Élevé : révocation, ventes non envoyées | P10 |
| `Acces-Reserve` | `NoAccessView` | auth/…/require_permission, core/router/app_router | Fait en P10. Existe sur trois onglets et le détail d'une vente ; les autres pages protégées renvoient à l'accueil sans message. Comportement conservé | Moyen : garde des routes | P10 |

## Paramètres et abonnement (P11)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Parametres`, `Parametres-Sombre`, `Parametres-Suite`, `Role-Caissier-Parametres`, `Role-Gerant-Parametres`, `Deconnexion` | `/settings` | settings_page, settings_row | 1, 2 : 5 sections | Élevé : visibilité par rôle, déconnexion | P11 |
| `Magasin` | `/settings/store` | auth/…/store_setup_page | 1 | Moyen : TVA | P11 |
| `Recus` | `/settings/receipts` | receipt_settings_page | 1, 2 : la feuille devient une page. Aperçu PDF et 58 mm (D-50) non dessinés | Moyen | P11 |
| `Compte`, `Compte-Email`, `Mot-De-Passe-Confirmer`, `Supprimer-Compte`, `Supprimer-Compte-Confirmer` | `/settings/account`, `/settings/account/pin`, feuilles | account_page, change_pin_page, account_email_sheet, delete_account_sheet | 1, 2 : une page « Mon compte » ; « Modifier le PIN » ajouté (A-13) | Élevé : suppression du compte | P11 |
| `Imprimante-Autoriser`, `Imprimante-Choisir`, `Imprimante-Connectee`, `Imprimante-Echec` | `/settings/printer` | printing/…/bluetooth_setup_page | 1. Les étapes de D-27 existent | Élevé : imprimante réelle nécessaire | P11 |
| `Synchro`, `Synchro-Attente`, `Synchro-En-Cours`, `Synchro-Echec` | `/settings/sync` | sync_status_page | 1 | Moyen | P11 |
| `Abonnement`, `Abonnement-Verification`, `Formule-Decouverte`, `Formule-Starter`, `Formule-Expiree`, `Formule-Refusee` | `/settings/subscription` | subscription_page | 1 ; 4 : « Assistance prioritaire » vient du serveur (B-03) ; 3, 4 : jours restants, comparaison, historique des paiements (D-29) non dessinés | Élevé : offres réelles | P11 |
| `Abonnement-Payer`, `Abonnement-Envoye` | `/settings/subscription/pay` | subscription_payment_page | 1 | Élevé : paiement | P11 |
| `Abonnement-Requis`, `Formule-Activite`, `Formule-Billets`, `Formule-Cloture`, `Formule-Employe`, `Formule-Equipe`, `Formule-Historique`, `Formule-Mouvements` | feuille | upgrade_sheet | 1 | Élevé : droits par formule | P11 |

## Tablettes, paysage, iPhone (P3, puis chaque phase)

Aujourd'hui, seuls le PIN, l'équipe et les pages de connexion ont une vraie disposition tablette. Tout le reste est l'écran du téléphone étiré.

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Tablette-Accueil`, `Tablette-Portrait-Accueil`, `Paysage-Accueil`, `Paysage-Accueil-iPhone`, `Accueil-iPhone`, `Accueil-iPhone-Sombre`, `Ancien-iOS-Accueil-iPhone` | `/home` | core/router/main_shell, home_page | 2 : rail, deux colonnes ; 5 : barre iPhone (A-03) | Moyen | P3, P5 |
| `Tablette-Vendre`, `Tablette-Vendre-Liste`, `Tablette-Large-Vendre`, `Tablette-Portrait-Vendre`, `Tablette-Portrait-Liste`, `Tablette-Vendre-Nuit-Sombre`, `Paysage-Vendre`, `Paysage-Vendre-iPhone`, `Vendre-Grille-iPhone`, `Vendre-Grille-iPhone-Sombre`, `Vendre-Liste-iPhone`, `Vendre-Quantite-iPhone`, `Ancien-iOS-Vendre-iPhone` | `/sales/new` | new_sale_page | 2 : catalogue et panier côte à côte | **Critique** : rotation pendant une vente | P6 |
| `Tablette-Encaisser`, `Tablette-Portrait-Encaisser`, `Tablette-Vente-Reussie`, `Paysage-Encaisser`, `Paysage-Encaisser-iPhone`, `Paysage-Vente-Reussie`, `Paysage-Vente-Reussie-iPhone`, `Encaisser-Especes-iPhone`, `Vente-Reussie-iPhone` | `/sales/checkout` | sale_checkout_page | 2 : panneau latéral au lieu d'une page | **Critique** | P6 |
| `Tablette-Stock`, `Tablette-Portrait-Stock`, `Tablette-Nouveau-Produit`, `Paysage-Stock`, `Paysage-Stock-iPhone`, `Stock-iPhone`, `Stock-Fiche-iPhone`, `Stock-Ajuster-iPhone`, `Ancien-iOS-Stock-iPhone` | `/stock` | stock_overview_page, product_detail_page | 2 : liste et fiche | Moyen | P7 |
| `Tablette-Historique`, `Tablette-Portrait-Historique`, `Tablette-Retour`, `Paysage-Historique`, `Paysage-Historique-iPhone`, `Historique-iPhone` | `/sales/history` | sales_history_page, sale_detail_page | 2 : liste et détail | Moyen | P8 |
| `Tablette-Caisse`, `Tablette-Cloture`, `Tablette-Portrait-Caisse`, `Paysage-Cloture`, `Paysage-Cloture-iPhone`, `Caisse-iPhone`, `Caisse-Confirmer-iPhone` | `/cash`, `/cash/close` | cash_register/ | 2 : comptage et récapitulatif. L'aveugle est à préserver | **Critique** | P9 |
| `Tablette-Profils` | `/pin-login` | operator_unlock_page | 1 : existe déjà | Moyen | P4 |
| `Tablette-Equipe` | `/settings/team` | team_page | Fait en P10 | Faible | P10 |
| `Tablette-Parametres`, `Tablette-Portrait-Parametres`, `Paysage-Parametres`, `Paysage-Parametres-iPhone`, `Parametres-iPhone`, `Magasin-iPhone` | `/settings` | settings_page | 2 : menu et panneau | Moyen | P11 |

## Visites guidées (P12)

| Écran maquette | Écran Flutter | Fichiers concernés | Écart | Risque | Phase |
|---|---|---|---|---|---|
| `Visite-Accueil`, `Visite-Accueil-Caisse`, `Visite-Vendre`, `Visite-Vendre-Vue`, `Visite-Vendre-Encaisser`, `Visite-Stock`, `Visite-Caisse`, `Visite-Cloture`, `Visite-Retour` | par-dessus `/home`, `/sales/new`, `/inventory`, `/cash`, `/cash/close`, détail d'une vente | onboarding/widgets/tour_overlay, tour_launcher | Fait en P12, sans dépendance (A-04) | Moyen : ne jamais couper une vente | P12 |
