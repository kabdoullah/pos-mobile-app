# Avancement

| Phase | Statut | Branche | Validation |
|---|---|---|---|
| P0 Audit et préparation | Terminée | `docs/refonte-p0` | Validée le 27 décembre 2026 |
| P1 Fondations | Terminée | `feat/refonte-p1-fondations` | Validée le 28 décembre 2026 |
| P2 Composants partagés | Terminée | `feat/refonte-p2-composants` | Validée le 28 décembre 2026 |
| P3 Navigation | Terminée | `feat/refonte-p3-navigation` | Validée le 28 décembre 2026 |
| P4 Connexion et inscription | Terminée | `feat/refonte-p4-connexion` | Validée le 28 décembre 2026 |
| P5 Accueil | Terminée | `feat/refonte-p5-accueil` | Validée le 28 décembre 2026 |
| P6a Vendre | Terminée | `feat/refonte-p6a-vendre` | Validée le 28 décembre 2026 |
| P6b Encaisser | Terminée | `feat/refonte-p6b-encaisser` | Validée le 28 décembre 2026 |
| P7 Produits et stock | Terminée | `feat/refonte-p7-stock` | Validée le 28 décembre 2026 |
| P8 Historique et retours | Terminée | `feat/refonte-p8-historique` | Validée le 29 décembre 2026 |
| P9 Caisse | Terminée | `feat/refonte-p9-caisse` | Validée le 29 décembre 2026 |
| P10 Équipe, activité, appareils | Terminée | `feat/refonte-p10-equipe` | Validée le 29 décembre 2026 |
| P11 Paramètres et abonnement | Terminée | `feat/refonte-p11-parametres` | Validée le 1er janvier 2027 |
| P12 Visites guidées et finitions | Terminée | `feat/refonte-p12-visites` | Validée le 1er janvier 2027 |
| P13 Validation finale | Terminée | `feat/refonte-p13-validation` | Validée le 2 janvier 2027 |

Arbitrages rendus : A-01 (polices Phosphor embarquées) et A-02 (branche `refonte/ui`), le 27 décembre 2026 ; A-03 (vraie barre d'onglets d'iOS), A-12 (profils puis PIN, sur deux écrans), A-06 (« Premiers pas » gardés, redessinés, jusqu'à la P12), A-05 (dessins des produits), A-08 (grille au départ) et A-07 (« Vente enregistrée » en plein écran), le 28 décembre 2026 ; A-04 (visites guidées sans dépendance), le 1er janvier 2027.

## P13 — 2 janvier 2027

**Fait**

- Écran de démarrage blanc, icône et nom de l'app, comme `M-Demarrage`. Le même en clair et en sombre. Android 12 et suivants : icône seule.
- Champ de saisie : « Suivant » passe au champ suivant au lieu de s'arrêter sur l'œil ou le bouton de scan. Défaut déjà présent en 1.9.0. Test : `app_text_field_next_test`.
- `integration_test/daily_journey_test.dart` : la journée type de bout en bout, serveur simulé. Réussi sur iPhone simulé.
- Suite complète du 2 janvier : 2 329 tests réussis ; analyse sans remarque.
- Tailles, 1.9.0 puis refonte : iPhone 28,7 et 28,4 Mo ; Android (arm64) 28,7 et 28,7 Mo.
- iPhone 12 Pro Max, 1.9.0, staging : parcours 1 réussi (inscription, boutique, PIN, trois produits, ouverture, première vente).

**iPhone 12 Pro Max (iOS 27), refonte, staging, 2 janvier 2027**

- Mise à jour 1.9.0 → refonte avec trois ventes non envoyées : compte, PIN, caisse ouverte et stock gardés ; ventes envoyées une fois, reçus n° 2, 3 et 4.
- Parcours 1 : inscription avec la seule touche « Suivant », boutique, PIN, premier produit, ouverture, première vente, visites guidées.
- Parcours 2, partie Découverte : clôture avec écart (45 250 attendus, 45 000 comptés, commentaire obligatoire). Le retour client propose Starter.
- Parcours 3 : trois ventes en mode avion, envoyées seules au retour du réseau, reçus n° 6, 7 et 8.
- Parcours 5 : panier et montant gardés après rotation ; double appui sur « Valider la vente » = une vente.
- Reconnexion sur un téléphone vide : 8 ventes, 3 produits et stock retrouvés.
- Temps d'ouverture jusqu'à la première image (mesure d'Apple, 8 ouvertures) : 0,19 s en 1.9.0, 0,19 s avec la refonte. La fluidité n'est pas mesurée.
- Écran de démarrage conforme, teinte exacte (154, 85, 39). Après une mise à jour, iOS peut montrer l'ancien écran brun tant que son cache n'est pas vidé.
- Derniers correctifs revus : bloc caisse, ventes et produits du stock annoncés comme des boutons ; « Nouvelle vente » à la même hauteur que les autres actions du bas (vente n° 9).

**Xiaomi 22101316UG (Android 14), staging, 2 janvier 2027**

- Mise à jour 1.9.0 → refonte avec une ouverture de caisse et trois ventes non envoyées : compte, PIN, caisse (35 000 dans le tiroir) et total (22 500) gardés ; ventes envoyées une fois, reçus n° 2, 3 et 4.
- Parcours 1 : inscription, boutique, PIN, premier produit, ouverture, première vente, stock de 10 à 9, visites guidées.
- Parcours 2, partie Découverte : clôture avec écart (39 500 attendus, 39 400 comptés) puis clôture juste ; 24 000 en espèces et 3 000 en mobile money avec une vente « Les deux ». Le retour client propose Starter.
- Parcours 3 : trois ventes hors ligne, réseau coupé pour l'app seule. Envoyées une fois en revenant dans l'app, reçus n° 6, 7 et 8. Le mode avion n'a pas été essayé sur ce téléphone.
- Parcours 5 : rotation pendant l'encaissement et trois appuis sur « Valider la vente » = une vente (n° 5).
- Thème sombre, page Imprimante et bouton Retour du système vérifiés.
- Ouverture à froid (Android, 6 mesures) : 0,29 à 0,35 s. Pas de mesure comparable en 1.9.0 ; fluidité non mesurée.
- En mode sombre, ce téléphone affiche l'écran de démarrage sur fond gris foncé alors que l'app demande du blanc. Cela vient sans doute de Xiaomi ; non vérifié sur une autre marque.
- Retour du système depuis un onglet autre qu'Accueil : l'app passe en arrière-plan, comme en 1.9.0. Non modifié.

**Formule Business, même téléphone, boutique de test du staging, 2 janvier 2027**

- Parcours 2 complet : ouverture en billets et pièces (20 000), vente avec monnaie à rendre, vente Orange Money, sortie de 1 500, entrée de 3 000, retour d'un article avec double appui (un seul retour), clôture détaillée juste (23 500).
- Parcours 4 : employé créé, activé, PIN trop simple refusé ; passation sans clôture, puis avec clôture ; le caissier ouvre et ferme sa propre caisse. Il ne voit ni prix d'achat, ni marge, ni ajustement, ni retour. L'activité montre chaque étape avec son auteur.

**Défauts d'affichage Android corrigés**

- Bande noire sous la barre du bas, et sous tous les écrans clairs (déjà en 1.9.0) : l'app passe maintenant derrière la zone des gestes. Test : `system_bars_test`.
- Passage au noir entre l'écran de démarrage et l'app, téléphone en mode sombre (déjà en 1.9.0) : fond blanc.
- « Vente enregistrée » : « Nouvelle vente » touchait la barre du système. Même marge que les autres pages ; sur iPhone, le bouton remonte de 10 points. Six images de référence mises à jour.
- Écrans du code (PIN, création, changement, activation) : sur un téléphone haut, un grand vide restait sous le clavier. Il descend en bas, sous le pouce ; le nom et les points se centrent au-dessus, un titre de page reste en haut. Écart avec la maquette, qui plaçait tout en haut, demandé le 2 janvier. Tablette et paysage inchangés. Test : `code_entry_layout_test`.

**Erreurs préexistantes corrigées**

- Totaux du jour (`watchTodayStats`) : une vente « Les deux » était comptée entièrement en mobile money, et un remboursement en espèces pouvait rendre le total des espèces négatif. Chaque part va maintenant à son moyen, comme dans le montant attendu du tiroir. Correction acceptée le 2 janvier. Vérifiée sur iPhone : 10 750 en espèces, 8 000 en mobile money. Test : `sales_today_payment_split_test`.
- Lecteurs d'écran : six lignes touchables étaient lues comme du texte (bloc caisse, dernières ventes, stock bas, historique, stock, opérations à vérifier). Elles s'annoncent comme des boutons. Test : `tappable_rows_semantics_test`.

- Employé bloqué après son activation : le choix du vendeur le laissait « à activer » et redemandait un code déjà utilisé. L'app ne mettait pas à jour sa liste locale des membres, et le serveur n'augmente pas `roster_version` à l'activation. L'app note maintenant chaque PIN accepté par le serveur, et corrige la liste quand le propriétaire ouvre « Équipe ». Correction acceptée le 2 janvier. Tests : `members_repository_test`, `auth_status_transitions_test`. Vérifiée sur le Xiaomi : PIN réinitialisé, activation, changement de vendeur, puis retour avec le PIN, aussi après un redémarrage de l'app. La correction par « Équipe » pour un employé activé ailleurs n'est vérifiée que par test automatique.
- Mouvements de stock pour un caissier : le serveur exige `stock.adjust`, l'app montrait quand même « Derniers mouvements » et « Mouvements de stock ». Chargement d'environ 40 s, puis un message qui parlait à tort de connexion. Ces entrées et leurs pages demandent maintenant le même droit que le serveur. Correction acceptée le 2 janvier. Test : `inventory_product_permissions_test`.

**Reste à corriger sur le serveur, hors de cette mission**

- L'activation d'un employé devrait augmenter `roster_version`. Sans cela, sur les autres téléphones de la boutique, l'employé reste « à activer » tant que le propriétaire n'y a pas ouvert « Équipe ». Pour les clients en 1.9.0, le propriétaire peut modifier le nom de l'employé.

**Construction Android : attention avant publication**

- Constaté le 2 janvier sur ce Mac, avec la 1.9.0 comme avec la refonte : après une première construction, `flutter build apk --release` peut réussir et livrer un APK qui contient l'ancien code. L'étape `mergeDevReleaseJniLibFolders` se croit à jour. Essais faits dans un dossier temporaire ; cause exacte non trouvée.
- Avant toute version publiée : `make clean`, puis `make install`, puis `make build-aab`.

**À faire**

- VoiceOver : écoute sur un vrai iPhone. Les libellés et les zones ont été lus par l'outil d'Apple, pas écoutés.
- Imprimante : non testé, aucun appareil disponible.

## P12 — 1er janvier 2027

**Fait**

- Six visites guidées, une par écran : Accueil (2 étapes), Vendre (3), Stock, Ma caisse fermée, Clôture, détail d'une vente (1 chacune).
- Chaque visite s'ouvre une fois par personne, à la première ouverture de son écran. « Passer » et le bouton Retour l'arrêtent pour de bon.
- « Revoir les visites guidées », dans Paramètres, remplace « Revoir le tutoriel » : chaque visite revient avec son écran.
- Retirés : pages Bienvenue et tutoriel, « Premiers pas » de l'accueil (D-13, A-06).
- Finitions : huit composants et huit jetons ou mesures plus utilisés sont supprimés.
- Contrats d'API, base de données et backend inchangés. Aucune dépendance ajoutée.
- Captures dans [captures-p12](captures-p12/), dont la comparaison avec chaque maquette.

**Décisions rendues pour cette phase**

| Sujet | Décision |
|---|---|
| A-04, `showcaseview` | Non retenu après essai : le cadre saute au lieu de glisser, sans contour ambré ni flèche, l'écran dessous est lu par le lecteur d'écran. Notre propre bulle |
| Qui voit les visites | Tout le monde, une fois chacun, commerçants déjà clients compris |
| Vendre, étape 3 | La maquette montre « Encaisser » avec un panier rempli, ce qui contredit « jamais pendant une vente ». Le cadre entoure la barre du panier, et le texte dit que « Encaisser » y apparaît |

**Protections**

| Risque | Ce qui l'empêche |
|---|---|
| Visite pendant une vente | Panier vide exigé. Elle attend aussi la fin d'une passation, la fermeture d'une feuille ou du clavier |
| Un appui sur la visite agit sur l'écran dessous | Rien ne passe à travers ; la sortie dure assez pour absorber un double appui |
| Montrer une action interdite | L'étape est sautée si l'élément n'est pas affiché ou si le droit manque |
| Réglages du téléphone illisibles | Aucune visite ; l'application marche normalement |
| Liste qui bouge, rotation | Le cadre suit l'élément ; si l'élément disparaît, la visite passe à la suite |

**Écarts gardés avec les maquettes**

- Sur tablette et en paysage, l'étape 3 de Vendre montre le panneau du panier ; « Encaisser » y est déjà, grisé : le texte dit donc qu'il « s'active ».
- Sur tablette, la visite du Stock montre « Ajuster le stock » dans la fiche : la liste n'y a pas de touche « Ajuster ».
- « 1 sur 3 » est en 15 au lieu de 14, la plus petite taille de l'application.
- Le produit montré est le premier de la liste, pas celui de la maquette.

**Limites**

- Petit écran et texte à 200 % : la bulle recouvre une partie de l'élément. Son texte et ses boutons restent visibles.
- Dans ce même cas, l'accueil ne montre que sa première étape : le tiroir est trop bas pour être affiché.
- Les visites vues sont gardées sur l'appareil. Une réinstallation ou un nouveau téléphone les montre à nouveau.
- Deux anciennes clés (`welcome_pending_user_id`, `first_steps_hidden_users`) restent sur les téléphones déjà équipés, sans effet.

**Vérifications**

- Suite complète : 2 304 tests, aucun échec. `flutter analyze` : aucun défaut. 32 images de référence pour les visites.
- Pendant la phase, une image de la caisse sur tablette a échoué : l'ancienne référence avait été prise avant le chargement du logo du menu. L'essai attend maintenant le logo ; l'application n'a pas changé.
- Protections retirées une à une (23 essais) : 22 retraits font échouer un test. Le dernier est sans effet : caisse fermée, l'accueil n'affiche rien à montrer. Deux tests ont été ajoutés pour y arriver.
- iPhone et iPad simulés, vrais écrans et vrai routeur, serveur simulé : les six visites, la rotation, le double appui, la vente en cours, la relance de l'application et « Revoir les visites guidées ».
- Deux défauts trouvés et corrigés pendant la phase : sur petit écran, la bulle couvrait l'élément (la liste remonte maintenant) ; sur tablette, le texte disait que « Encaisser » apparaît alors qu'il est déjà là, grisé.

**Non vérifié**

- Android : tests et images seulement, pas d'appareil ni d'émulateur.
- VoiceOver : l'arbre d'accessibilité ne contient que la bulle pendant une visite (tests et simulateurs) ; l'écoute sur un vrai iPhone reste à faire en P13.

## P11 — 1er janvier 2027

**Fait**

- « Paramètres » : Commerce, Équipe et compte, Application, Aide, Compte. Chaque ligne dit son état (« MTP-II connectée », « Business, actif »).
- « Mon magasin », « Reçus » et « Mon compte » sont de vraies pages, avec « Enregistrer » fixé en bas. Elles remplacent trois feuilles.
- « Reçus » : l'aperçu est le ticket de la dernière vente, et suit la saisie.
- « Modifier le PIN » : nouveau, depuis « Mon compte ».
- « Imprimante » : autoriser, choisir, connectée, échec. Un écran par situation.
- « Synchronisation » : tout est envoyé, en attente (avec le détail par type), en cours, échec.
- « Mon abonnement » : la formule de la boutique d'abord, une seule touche principale. « Payer » et « Demande envoyée » redessinés, ainsi que la feuille « comprise dans la formule … ».
- Tablette et téléphone en paysage : la liste à gauche, le réglage choisi à droite.
- Contrats d'API, base de données et backend inchangés. Aucune dépendance ajoutée.
- Captures dans [captures-p11](captures-p11/).

**Décisions rendues pour cette phase**

| Sujet | Décision |
|---|---|
| A-13, « Modifier le PIN » | Ajouté. Le serveur savait déjà le faire ; il faut internet et le mot de passe du compte |
| Aperçu du reçu | La vraie dernière vente. Sans vente : « Vos articles et le total », jamais d'exemple inventé |
| Référence du paiement Wave, absente de la maquette | Gardée, facultative, sous le numéro |
| Paiement en vérification | La formule en vigueur, sans bouton, sous le message et le détail de la demande |

**Protections**

| Risque | Ce qui l'empêche |
|---|---|
| Caisse inaccessible après un changement de PIN raté | L'ancien code reste valable, et la session ouverte, tant que le serveur n'a pas accepté le nouveau |
| PIN changé par quelqu'un d'autre | Propriétaire seulement, mot de passe du compte valable 5 minutes, redemandé s'il est trop ancien |
| Deux demandes de paiement, deux enregistrements pour un double appui | Verrou dès le premier appui |
| Saisie perdue par un retour ou un appui dans la liste | « Abandonner ces changements ? » |
| Rotation du téléphone pendant une saisie | En paysage, un formulaire s'ouvre en plein écran et garde la saisie |
| Ventes perdues à la déconnexion | Règle inchangée : refusée si la caisse est ouverte ou non envoyée ; sinon le nombre en attente est dit |
| Suppression du compte par erreur | Deux étapes et le mot de passe ; un double appui n'avance que d'une étape |

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Synchronisation dans la liste | Lien « Relancer » en cas d'échec | La ligne ouvre la page, qui a le bouton « Envoyer maintenant » |
| Informations fiscales | Repliées | Toujours visibles |
| E-mail non confirmé | Un appui renvoyait le lien | « Renvoyer » renvoie ; la ligne sert à corriger l'adresse |
| Retour avec une saisie non enregistrée | Perdue sans rien dire | Confirmation |
| Imprimante enregistrée mais absente de la liste | Rien | Elle reste visible, avec « Tester » et « Oublier » |

**Écarts gardés avec les maquettes**

- « Choisir Starter » reste proposé à une boutique Business, et Découverte reste affichée après une expiration : les retirer serait une décision commerciale.
- Aperçu : adresse, téléphone, NCC, vendeur et pied de page sont affichés parce qu'ils sont imprimés. « Merci de votre visite ! » est déjà imprimé sur chaque reçu : si le commerçant l'écrit aussi en pied de page, il apparaît deux fois.
- Aperçu : le montant reçu en espèces n'est pas enregistré (B-02), l'aperçu montre le total.
- Formule expirée : pas de date, le serveur ne la donne pas.
- Pendant un envoi, « Dernier envoi réussi » n'est pas affiché : l'information n'est pas gardée à ce moment.
- Gérant : même ordre de lignes que le propriétaire, et « Appareils » gardé pour qui en a le droit.
- Textes des formules : ceux du serveur. « Assistance prioritaire » n'y est pas encore (B-03).
- « Revoir le tutoriel » garde son nom jusqu'à la P12.
- Feuille d'offre : « par mois » est écrit même si le serveur vendait une autre durée. Texte déjà présent, sans effet avec les offres actuelles.
- Jours restants, comparaison et historique des paiements (F-07, B-04), recherche dans les Paramètres (F-06), PDF et 58 mm (F-12) : hors de cette phase.

**Corrigé pendant la phase, défauts déjà présents**

- iPhone : le nom de l'écran précédent était coupé s'il était long (« Para… »). Il s'affiche en entier, ou pas du tout s'il ne tient pas.
- Lecteur d'écran, « Mon abonnement » : la touche était lue avec toute la liste (« Tout Starter, Gestion des employés… Renouveler Business »). Elle est lue seule.
- Tablette : le trait du bas de la ligne choisie était à moitié caché par le séparateur, dans Paramètres et dans Équipe.
- Test de la passation (P9) : il lisait l'heure du Mac et échouait après 18 h (« Bonsoir »). Heure figée ; l'application et l'image n'ont pas changé.
- Téléphone couché, clavier ouvert : le bouton fixe coupait le champ en cours. Il s'efface le temps de la saisie, comme dans Vendre et Stock ; un appui à côté ferme le clavier.

**Vérifications**

- Suite complète : 2 229 tests, aucun échec. `flutter analyze` : aucun défaut. 65 images de référence pour les Paramètres ; 5 de l'équipe refaites (trait de la ligne choisie).
- Protections retirées une à une (40 essais) : chaque retrait fait échouer un test. Quatre tests ont été renforcés pour y arriver.
- iPhone et iPad simulés, vrais écrans et vrai routeur, serveur simulé. Joué en trois parties : boutique (rotation, clavier, abandon, double appui), reçus, mot de passe et code PIN, abonnement et paiement, synchronisation, thème, déconnexion annulée, page Imprimante.
- Les trois défauts corrigés ci-dessus (lecteur d'écran, trait du bas, téléphone couché) ont été trouvés pendant ces essais.
- `ipad-simule.png` : les trois vues claires datent d'avant la correction du trait du bas ; la vue sombre et les images de référence montrent le cadre corrigé.

**Non vérifié**

- **Impression sur une vraie imprimante** : aucune disponible. Le code d'impression n'a pas changé, mais connexion, test et reçu sont à essayer avant la mise en vente.
- Android : tests et images seulement, pas d'appareil ni d'émulateur pour cette phase.
- Vrai serveur : paiement Wave, changement de PIN et envoi du logo n'ont pas été joués contre lui.
- VoiceOver sur un vrai iPhone : juste après un changement de thème, l'outil d'Apple dit les lignes « non touchables » jusqu'à l'écran suivant, alors que l'appui marche. À écouter en P13.

## P10 — 29 décembre 2026

**Fait**

- « Équipe » : activité et appareils en tête, puis les employés avec leurs ventes du jour. Filtres « Actifs », « En attente », et recherche à partir de six membres.
- Fiche d'un employé : ventes du jour, rôle, code PIN, puis les actions. « Désactiver » est à part, en bas.
- Ajouter un employé : nom et rôle, mot de passe du compte, puis le code d'activation en grand.
- « Activité » : ce qui s'est passé, par jour. Filtres par nature, période et membre.
- « Appareils » : téléphones actifs et retirés. « Retirer » pour celui-ci, « Révoquer » pour les autres.
- « Opérations à vérifier », « Opérations refusées » et « Accès réservé » au nouveau style.
- Tablette : la liste à gauche, la fiche à droite. Le menu de gauche reste visible sur toutes ces pages.
- Droits, règles, contrats d'API et base de données inchangés. Aucune dépendance ajoutée.
- Captures dans [captures-p10](captures-p10/).

**Décisions rendues pour cette phase**

| Sujet | Décision |
|---|---|
| Propriétaire dans la liste | Comme la maquette : montant du jour, et une fiche à lire, sans action |
| Période d'« Activité » à l'ouverture | Aujourd'hui, au lieu de 7 jours. Les 7 jours restent au choix |
| Version de l'app dans « Appareils » | Gardée, alors que la maquette ne la montre pas |

**Protections**

| Risque | Ce qui l'empêche |
|---|---|
| Code d'activation perdu avant d'être noté | Ni un appui à côté ni le retour du téléphone ne ferment la feuille |
| Code montré une seconde fois | Il n'est gardé nulle part : une fois la feuille fermée, il faut en créer un autre |
| Révocation par quelqu'un d'autre | Mot de passe du compte, valable 5 minutes |
| Téléphone retiré avec des ventes à envoyer | Le nombre est lu dans la base au moment de l'appui ; s'il en reste, le retrait est refusé |
| Deux employés, codes ou révocations pour un double appui | Verrou dès le premier appui |
| Actions sur le propriétaire | Absentes de sa fiche |

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Retirer ce téléphone | Bouton en bas de page | Sur la ligne de ce téléphone |
| « Actif » sur chaque employé | Affiché | Rien : seuls « en attente », « désactivé » et « suspendu » sont écrits |
| Journal | Frise, avec le nombre d'opérations par jour | Liste simple, sans ce nombre |
| Feuilles « Ajouter », « Modifier » et mot de passe | Un appui à côté les fermait | Fermeture par la croix ou le retour |

**Écarts gardés avec les maquettes**

- Bandeau « opérations à vérifier » dans « Équipe » : non dessiné, mais c'est le seul accès à cet écran.
- Note « ventes du jour enregistrées sur ce téléphone » : le montant ne compte pas les autres téléphones.
- Filtre « Événements » et mentions « hors ligne » et « à vérifier » du journal.
- Sans la formule Business, « Activité » reste visible et ouvre l'offre : les maquettes se contredisent sur ce point.
- Page protégée ouverte sans droit : toujours renvoyée à l'accueil.
- Onglets de la fiche (F-09), alerte sur l'accueil (F-10), recherche et filtre par appareil (B-05), dernier opérateur d'un appareil (B-06) : hors de cette phase.

**Corrigé pendant la phase, défauts déjà présents**

- Double appui sur « Annuler » ou « Confirmer » d'une fenêtre : la page du dessous se fermait aussi. Concernait toute l'app.
- Retrait d'un téléphone : le nombre de ventes à envoyer pouvait ne pas être encore chargé, et le retrait passer.
- Double appui sur « Ajouter » : la feuille du mot de passe s'ouvrait et se refermait aussitôt. Trouvé sur simulateur.
- « En attente d'… », coupé dans la liste (noté en P1).
- Le lecteur d'écran lisait l'initiale avant le nom : « K, Koffi ».

**Défaut déjà présent, non corrigé ici**

- Dans les 5 minutes après un mot de passe, « Réinitialiser le code PIN » agit sans rien demander.

**Tests** — ajoutés : `team_flows` et les images de référence `team_golden`. Adaptés : `team_page`, `member_detail_page`, `devices_page`, `activity_feed`, `activity_operations_to_review`, `settings_page_layout`, `sales_history_logic`, `core_dark_mode_contrast`.

**Vérifié**

- 2 092 tests réussis, aucun échec. Analyse et format sans remarque.
- Dix-huit protections retirées une à une, dans une copie : un test échoue pour dix-sept. La dernière fait double emploi : le mot de passe est redemandé par une autre voie.
- iPhone 18 Pro et iPad (A16) simulés, parcours entier joué par un robot : ajouter, mot de passe faux puis juste, code, tourner l'appareil, fiche, désactiver, activité, filtre par membre, à vérifier, retrait refusé, révoquer, puis hors ligne.

**Non vérifié**

- Android et appareils réels ; vrai serveur (les réponses de l'équipe, des appareils et du journal étaient simulées) ; lecteur d'écran.
- Sur simulateur : « Modifier », « Réactiver », « Réinitialiser le code PIN » et le retrait accepté. Les tests les couvrent.

## P9 — 29 décembre 2026

**Fait**

- « Ma caisse » : ce qu'il devrait y avoir dans le tiroir, comment on arrive à ce montant, entrées et sorties, mouvements du jour. Caisse fermée : dernier comptage et bouton pour ouvrir.
- « Ouvrir la caisse » : total seulement ou billets et pièces, reprise du dernier comptage, explication de ce qu'est le fond de caisse.
- « Clôturer la caisse » en deux étapes : on compte sans voir le montant attendu, puis l'écart s'affiche. Une fenêtre demande de confirmer.
- « Caisse clôturée », nouvel écran : l'écart et les chiffres du jour. « Terminé » mène à l'accueil.
- Historique par jour, détail d'une session, « Il reste une étape » quand le serveur demande une explication.
- « Passer la main » redessinée, toujours facultative.
- Tablette et téléphone en paysage : deux colonnes. Sur tablette, le menu de gauche reste visible.
- Calculs, règles, contrats d'API et base de données inchangés. Aucune dépendance ajoutée.
- Captures dans [captures-p9](captures-p9/).

**Décisions rendues pour cette phase**

| Sujet | Décision |
|---|---|
| Montant du tiroir dans « Passer la main » | Caché, contrairement à la maquette : il aurait donné la réponse à la personne qui compte ensuite |
| Chiffres de « Caisse clôturée » | Ceux du jour, comme l'accueil. Le caissier voit ses ventes, sans le bénéfice |
| Billets, pièces, entrées et sorties d'une session | Gardés, repliés |

**Protections**

| Risque | Ce qui l'empêche |
|---|---|
| Montant attendu vu avant le comptage | Il n'est pas sur la page à l'étape 1, même hors de l'écran, sur les cinq tailles testées |
| Écart sans explication | Bouton inactif ; des espaces seuls ne comptent pas |
| Deux clôtures, ouvertures, mouvements ou renvois pour un double appui | Verrou dès le premier appui, et boutons inactifs 600 ms après leur apparition |
| Page vidée ou quittée pendant l'enregistrement | Le comptage reste affiché ; le retour est bloqué jusqu'à la réponse |
| Comptage perdu sur tablette en touchant le menu | Confirmation « Abandonner ce comptage ? » |
| Vente ou retour interrompu perdu à l'ouverture | Pas de menu de gauche sur cet écran |

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Après la clôture | Détail de la session | « Caisse clôturée », puis l'accueil |
| Écart | « Déficit », « Excédent » | « Il manque », « Il y a en trop ». L'historique garde « Écart » et « Excédent », comme la maquette |
| Confirmation | Récapitulatif complet | Montant compté et écart |
| Bouton de clôture sans explication | Actif, puis erreur | Inactif |
| Pied du comptage | Nombre de billets et de pièces | Total seulement |
| Ligne « Remboursements » | Toujours affichée | Seulement s'il y en a |

Textes retirés, absents des maquettes : « Les montants finaux sont confirmés par le serveur », « Le mode choisi est gardé… », et la touche « 0 » du fond de caisse.

**Écarts gardés avec les maquettes**

- « Il reste une étape » : la maquette montre le montant du serveur et l'écart. Le téléphone ne les enregistre pas ; l'écran montre le montant compté et celui du téléphone. Les afficher demanderait une évolution à valider à part.
- Personne qui a clôturé : non affichée. Elle est en base, mais l'app ne la lit pas encore. Celle qui a ouvert est affichée.
- Quantités dans un cadre, car on peut aussi les taper. Pièce de 5 FCFA gardée.
- Flèche de retour gardée sur tablette. Motifs sur deux lignes au lieu de défiler.
- « Ce soir » et « Demain matin » ne s'affichent qu'aux heures où c'est vrai.
- Impression du rapport de clôture (F-05) : hors de cette phase.

**Corrigé pendant la phase**

- Titre « Ouvrez la caisse pour rembourser », coupé sur iPhone (noté en P8).

**Défauts déjà présents, non corrigés ici**

- Certains petits boutons ont une zone d'accessibilité aussi large que leur colonne : VoiceOver encadre plus large que le bouton. L'action reste la bonne. À voir en P13.

**Tests** — ajoutés : `cash_flow` et les images de référence `cash_golden`. Adaptés aux nouveaux textes : `cash_register_pages`, `cash_register_count_form`, `cash_register_handover`, `returns_pages`, `home_page_layout`.

**Vérifié**

- 2 018 tests réussis, aucun échec. Analyse et format sans remarque.
- Dix-sept protections retirées une à une, dans une copie : un test échoue à chaque fois.
- iPhone 18 Pro et iPad (A16) simulés, parcours entier joué par un robot : ouvrir, sortie, compter, tourner l'appareil, expliquer l'écart, confirmer, bilan, rouvrir, historique, session, « Passer la main ». Doubles appuis sur chaque bouton qui enregistre.
- Bases des deux simulateurs relues : 28 000 attendus, 27 500 comptés, écart de 500 en moins ; une seule clôture, une seule sortie de 2 000, caisse rouverte une seule fois à 27 500.

**Non vérifié**

- Android et appareils réels ; clôture envoyée à un vrai serveur, et son refus ; lecteur d'écran.
- Sur simulateur : la suite de « Clôturer et changer d'utilisateur » s'arrête au comptage. La fin est couverte par les tests.

## P8 — 29 décembre 2026

**Fait**

- Historique : ventes par jour avec leur total, recherche, périodes en un appui, ventes remboursées ou en attente signalées sur leur ligne.
- « Période » : un calendrier dans la feuille, sur 90 jours, avec des raccourcis. Activité l'utilise aussi.
- Détail d'une vente : ticket, réimpression, partage, « Retourner des articles » fixé en bas.
- Retour en deux étapes : les quantités, puis l'état de chaque article, le motif et le remboursement. Un récapitulatif demande de confirmer.
- Tablette et téléphone en paysage : la liste à gauche, la vente à droite. Sur tablette, le retour se fait dans le panneau de droite.
- Calcul du remboursement, contrats d'API et base de données inchangés. Aucune dépendance ajoutée.
- Captures dans [captures-p8](captures-p8/).

**Décisions rendues pour cette phase**

| Sujet | Décision |
|---|---|
| « Espèces reçues » et « Rendu » (A-09) | Le moyen de paiement à la place : ces montants ne sont pas enregistrés. Paiement mixte : les deux parts, déjà en base |
| « Retourner des articles » (A-11) | Fixé en bas |
| « Infos internes » | Coût total et marge brute seulement, comme la maquette. Le détail par article disparaît |

**Protections**

| Risque | Ce qui l'empêche |
|---|---|
| Deux retours pour un double appui | Verrou de la feuille de confirmation à la fin de l'écriture ; même identifiant de retour si l'on réessaie |
| Remboursement en espèces sans caisse ouverte | L'app demande d'ouvrir la caisse ; rien n'est enregistré avant |
| Saisie perdue sur tablette, en touchant une autre vente | Confirmation « Abandonner ce retour ? », sur téléphone aussi |
| Saisie perdue en tournant l'appareil | Le retour garde son état quand la disposition change |
| Caissier : marge, retours, ventes des autres | Lignes absentes ; la vente d'un autre reste fermée |

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Articles d'une vente | « 2 × 1 500 » | « Huile végétale 1 L, 2 » et le total de la ligne : le prix à l'unité n'est plus affiché |
| Résumé dans la liste | « + 1 autre » | « + 1 » |
| Synchronisation | Indicateur dans l'en-tête | Bandeau hors ligne, et « En attente de synchro » sur la ligne |
| Titres de section | Collés en haut de leur ligne | Centrés, comme les maquettes : ils descendent de 10 points dans l'accueil et le stock aussi |

**Écarts gardés avec les maquettes**

- Remboursement : la maquette ne montre que les espèces. Le choix du mode reste, car l'app l'enregistre.
- Motif « Autre », avec son commentaire obligatoire : gardé.
- Flèche de retour ajoutée dans le panneau de la tablette : la maquette ne montre pas comment en sortir.
- « Vendeur » affiché seulement au caissier ; avis des 30 jours en Découverte et « Configurer » sans imprimante : gardés.

**Corrigé pendant la phase**

Les deux premiers défauts ont été trouvés par le robot sur l'iPhone simulé, puis reproduits par un test avant d'être corrigés.

- Un double appui sur « Rembourser » refermait le récapitulatif : le second appui touchait le voile, ou « Revenir ». Le récapitulatif ignore maintenant les appuis pendant 600 ms, et toucher à côté ne le ferme plus. « Fermer » et « Revenir » restent.
- Après l'ouverture de la caisse, le message « Validez de nouveau le retour » couvrait « Rembourser » pendant quatre secondes. Il se place au-dessus. Ce défaut existait avant la refonte.
- Des noms de produits longs coupaient le mode de paiement dans la liste.

**Défauts déjà présents, non corrigés ici**

- Titre « Ouvrez la caisse pour rembourser » coupé sur iPhone : corrigé en P9.
- Les messages d'impression couvrent quelques secondes le bouton du bas.
- Les autres feuilles de l'app peuvent aussi se refermer sur un double appui très rapproché. Elles n'ont pas été vérifiées une à une.

**Tests** — ajoutés : `history_pages` (29 tests) et 35 images de référence (`history_golden`). Adaptés aux nouveaux textes : `returns_pages`, `sales_pages_layout`, `sales_history_search`, `sales_history_logic`. Dix images de l'accueil et du stock mises à jour : seul le titre de section y a bougé.

**Vérifié**

- 1 908 tests réussis, aucun échec. Analyse et format sans remarque.
- Onze protections retirées une à une : un test échoue à chaque fois.
- iPhone 18 Pro simulé, parcours joué par un robot : liste, détail, quantités, rotation, caisse fermée, ouverture de la caisse, retour enregistré. Doubles appuis sur « Rembourser » et « Enregistrer le retour ».
- Base de l'iPhone simulé relue après le parcours : un seul retour, de 1 500 FCFA ; stock de l'huile passé de 40 à 41 ; vente d'origine inchangée. Caisse fermée, rien n'était enregistré.
- iPad (A16) simulé : liste, détail, quantités, rotation et étape 2 seulement.

**Non vérifié**

- iPad simulé : la confirmation et l'enregistrement. Calendrier « Période » : sur aucun simulateur. Le disque du Mac était plein ; ces étapes sont couvertes par les tests.
- Android et appareils réels ; vraie imprimante ; retour envoyé à un vrai serveur ; lecteur d'écran.

## P7 — 28 décembre 2026

**Fait**

- Stock : les alertes en premier, « Ajuster » sur chaque ligne, « Catégories » visible sans menu, « Nouveau produit » fixé en bas.
- Fiche produit : stock en grand dans un bandeau, prix et marge, trois derniers mouvements, photo.
- « Ajuster le stock » : entrée ou sortie, motifs en touches, ancien et nouveau stock avant de valider.
- Mouvements rangés par jour, avec une icône par motif.
- « Nouveau produit » : nom et prix d'abord, le reste sous « Facultatif ». « Modifier le produit », catégories et import redessinés.
- Tablette et téléphone en paysage : la liste à gauche, la fiche à droite. Sur tablette, « Nouveau produit » s'ouvre aussi à droite.
- Calculs, contrats d'API et base de données inchangés. Aucune dépendance ajoutée.
- Captures dans [captures-p7](captures-p7/).

**Décisions rendues pour cette phase**

| Sujet | Décision |
|---|---|
| Prix dans la liste Stock | Retiré, comme la maquette ; il est dans la fiche |
| Filtre « Stock bas » | Ne compte plus les ruptures, qui ont leur propre filtre, comme sur la maquette. L'alerte de l'accueil réunit toujours les deux |
| Ordre du filtre « Tous » | Ruptures, puis stocks bas, puis le reste par ordre alphabétique |
| Photo à la création | Ajoutée. Le produit est enregistré d'abord ; si la photo ne part pas, il reste et un message le dit |

**Protections**

| Risque | Ce qui l'empêche |
|---|---|
| Le caissier voit le prix d'achat ou la marge (B-01) | Fiche : lignes absentes sans le droit de gérer le catalogue. La donnée est toujours envoyée au téléphone par le serveur |
| Deux produits pour un double appui | Formulaire verrouillé dès le premier appui, vérification du nom comprise |
| Produit perdu parce que la photo échoue | Deux étapes séparées ; l'envoi continue après la fermeture du formulaire |
| Stock écrasé en modifiant un produit | Stock non modifiable dans le formulaire, et relu au moment d'enregistrer |
| Saisie perdue sur tablette en touchant la liste | Confirmation « Abandonner ce produit ? » |

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Employé sans le droit d'ajuster | « Ajuster » affiché dans la liste et dans l'historique d'un produit | Absent |
| Hors ligne, dans la fiche | Erreur au chargement des mouvements | Un bandeau explique ; vendre reste possible |
| Code-barres à la création | Champ et bouton « Scanner » | Touche « Scanner », et un lien pour le saisir à la main |
| Historique depuis « Modifier » | Lien dans le formulaire | « Voir tout », dans la fiche |
| Produit sans catégorie, dans le formulaire | « Sans catégorie » | « Aucune » : le texte tient dans le demi-champ |
| Note libre d'un ajustement | Champ toujours affiché | Après avoir choisi « Autre » |

**Écarts gardés avec les maquettes**

- Texte du résultat d'import : la maquette dit de corriger puis de réimporter le fichier. Le serveur ne reconnaît un produit déjà importé qu'à son code-barres : réimporter tout le fichier créerait des doublons. Le texte demande donc de ne garder que les lignes en erreur.
- Filtre « Catégorie », recherche en paysage, saisie manuelle du code et modèle CSV : absents des maquettes, présents dans l'app, donc gardés.
- Inventaire physique (F-04) et troisième action sur un doublon (F-03) : hors de cette phase.

**Défauts déjà présents, non corrigés ici**

- Import : « Ligne 18 » compte les produits, sans la ligne de titres ; dans Excel, c'est la ligne 19. Certains messages d'erreur du serveur peuvent être en anglais.
- Après « Supprimer le produit », on revient sur sa fiche, qui affiche « Produit introuvable ».

**Tests** — ajoutés : `catalog_product_photo`, `inventory_product_permissions`, `inventory_tablet`, l'ordre des alertes dans `inventory_stock_summary`, et 43 images de référence. Adaptés aux nouveaux textes et à l'ordre des champs : `catalog_product_form_*`, `catalog_barcode_reference`, `inventory_initial_stock`, `inventory_stock_adjustment`, `inventory_pages_layout`. `sales_side_panel` : un import, le composant de recherche ayant changé de dossier.

**Vérifié**

- 1 844 tests réussis, aucun échec. Analyse et format sans remarque.
- iPhone 18 Pro et iPad (A16) simulés, 1 000 produits, parcours joué par un robot : ajuster, fiche, mouvements, modifier, nouveau produit avec rotation et clavier ouvert, catégorie créée. « Ajouter 3 au stock » et « Enregistrer le produit » reçoivent un double appui.
- Base de données de chaque simulateur relue après le parcours : stock passé de 0 à 3 une seule fois, un seul produit créé, une catégorie ajoutée.
- iPhone simulé, photo choisie dans la galerie puis envoi impossible : le produit est gardé et le message s'affiche.

**Non vérifié**

- Envoi réussi d'une photo à un vrai serveur depuis « Nouveau produit » : seulement avec un serveur simulé.
- Choix d'une photo sur iPad : le robot n'a pas réussi à toucher la galerie.
- Android et appareils réels ; import d'un vrai fichier ; lecteur d'écran.

## P6b — 28 décembre 2026

**Fait**

- « Encaisser » : articles sur une ligne avec « Modifier », total en grand, remise, trois modes de paiement, monnaie à rendre dans un bandeau vert.
- « Vente enregistrée » en plein écran (A-07) : monnaie à rendre, ticket, reçu, et « Nouvelle vente » en bouton principal.
- Tablette : les deux étapes remplacent le panier dans le panneau de droite ; le catalogue reste utilisable.
- Téléphone en paysage : la vente à gauche, le montant à droite.
- Feuilles « Remise » et « WhatsApp », dialogues « Vider le panier » et « Ouvrez la caisse pour encaisser ».
- Calculs, contrats d'API et base de données inchangés. Aucune dépendance ajoutée.
- Captures dans [captures-p6b](captures-p6b/).

**Protections**

| Risque | Ce qui l'empêche |
|---|---|
| Deux ventes pour un double appui | Une seule demande à la fois ; bouton, panier et paiement bloqués pendant l'enregistrement |
| Article ajouté pendant l'enregistrement, puis perdu quand le panier se vide | Catalogue, scanner, feuille « Quantité » et « Créer » bloqués le temps d'enregistrer |
| « Annuler » un retrait après la vente : l'article irait au client suivant | Le message se ferme à la validation et n'a plus d'effet |
| Retour d'Android qui ferme l'app après une vente | La confirmation s'affiche à la même place ; Retour mène à Vendre, panier vide |
| Montant perdu en tournant l'appareil | Une seule vue pour toutes les tailles |
| Double appui sur « Encaisser » : le second toucherait « Valider la vente », affiché à la même place | Ce bouton, comme « Nouvelle vente », ignore les appuis pendant 0,6 s (`LateTapGuard`) |

Les deux risques d'article perdu ou transmis existaient avant cette phase.

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Après une vente | Feuille ; « Imprimer le reçu » en principal | Plein écran ; « Nouvelle vente » en principal |
| Articles | Tous affichés, on touche une ligne | Une ligne ; « Modifier » les déplie |
| Montant insuffisant | « Il manque » en bas | Phrase sous le champ, avec quoi faire |
| Espèces exactes | « À rendre : 0 » | Pas de bandeau |
| Caisse fermée à la validation | Écran d'ouverture direct | Un dialogue explique d'abord que le panier est gardé |
| Montants saisis | 10000 | 10 000, aussi dans les écrans de caisse |
| Champ de montant en grand | 55 de haut | 60, aussi dans la feuille de remise |

**Écarts gardés avec les maquettes**

- « Les deux » ne demande pas l'opérateur : l'app et le serveur ne savent pas l'enregistrer (B-07).
- Raccourcis d'espèces : calcul actuel gardé, donc parfois moins de touches (F-13).
- « Modifier » reste sur tablette : c'est là que se fait la remise sur une ligne.
- « Remise sur le total » et « Paiement » restent affichés dans tous les modes.

**Défauts trouvés sur simulateur dans une première version de cette phase, corrigés**

- Tablette : un double appui sur « Encaisser » enregistrait une vente non demandée.
- Téléphone : un double appui sur « Valider la vente » fermait aussitôt la confirmation ; la monnaie à rendre n'était pas vue.
- Clavier ouvert : la monnaie à rendre et « Il manque… » étaient cachés sous le bouton.
- iPhone, après une rotation : VoiceOver recevait une position fausse pour le champ et le bouton.

**Tests** — retirés avec l'ancienne feuille : `sales_confirmation_sheet`, `sales_confirmation_back`. Leurs cas sont repris dans `sales_confirmation_view` et `sales_checkout_back`. Ajoutés aussi : `sales_checkout_view`, `sales_side_panel`, `core_amount_banner`, `core_segmented_control`, et 38 images de référence. Adaptés à l'écran actuel : `sales_new_sale_page`, `sales_checkout`, `sales_amount_input`, `sales_discount_sheet`, `sales_whatsapp_receipt_sheet`, `sales_confirmation_status`.

**Vérifié**

- 1 779 tests réussis, aucun échec. Analyse et format sans remarque.
- iPhone 18 Pro et iPad (A16) simulés, hors ligne, parcours joué par un robot : montant insuffisant, monnaie, rotation avec le clavier ouvert, WhatsApp, Wave, remise et deux paiements, retour au panier. Chaque « Encaisser » et chaque « Valider la vente » reçoit un double appui.
- Base de données de chaque simulateur relue après le parcours : trois ventes, montants exacts, aucune en double, toutes en attente d'envoi.

**Non fait ou non vérifié**

- Android, iPad et iPhone réels ; vraie imprimante ; TalkBack et VoiceOver à l'écoute.
- Sur l'iPhone simulé, le premier geste de chaque session du robot n'a pas atteint la barre d'onglets ; les suivants, et ceux d'un second lancement, oui. À vérifier sur un vrai iPhone.
- Envoi réel par WhatsApp et reçu PDF.

**Déjà présent, non corrigé**

- Caisse fermée par un autre geste entre la vérification et l'écriture de la vente : lu dans le code, très peu probable.
- Feuille WhatsApp : si la lecture de la boutique échouait, le bouton resterait sur « Ouverture… ». Lu dans le code, non reproduit.

## P6a — 28 décembre 2026

**Fait**

- Catalogue en grille de 2 colonnes ou en liste. Produit au panier : touche choisie, avec −, la quantité et +.
- Grille pour qui n'a jamais choisi ; un choix déjà fait est gardé (A-08).
- Image d'un produit : sa photo, sinon un dessin si son nom contient un mot connu (riz, huile, savon, lait, eau, sucre, tomate, bougie), sinon deux initiales (A-05).
- Panier fixe en bas sur téléphone ; à droite sur tablette et sur téléphone en paysage, avec les lignes et la remise.
- Recherche, « Créer « … » », catalogue vide, chargement, caisse fermée, stock insuffisant, feuille « Quantité », scanner, caméra bloquée.
- Prix, limite de stock, scan, appui long et vente hors ligne : règles inchangées. `cart_provider` et `scan_controller` ne sont pas modifiés. Aucune dépendance ajoutée.
- Captures dans [captures-p6a](captures-p6a/).

**Changements visibles à connaître**

| Sujet | Avant | Maintenant |
|---|---|---|
| Bouton de la barre | « Encaisser · 9 000 FCFA » | « Encaisser » ; le total est à gauche |
| Catégories, caisse fermée | Affichées | Masquées, tout le catalogue s'affiche (maquette) |
| « − » à la quantité 1 | Corbeille | « − » ; retire toujours l'article, avec « Annuler » |
| Articles scannés | Quantité seule | − et +, avec les mêmes limites que le panier |
| Image des produits | Colis gris | Dessin ou initiales, aussi dans Stock, Accueil, Encaisser et Retours |
| Imprimante, téléphone en paysage | Dans l'en-tête | Absente (maquette) ; en portrait ou dans Paramètres |
| Bouton des écrans vides | 52 de haut | 60, comme les maquettes, dans toute l'app |

**Ajouts par rapport aux maquettes**

- État d'envoi gardé à côté du titre (« 1 en attente ») ; une icône quand la place manque.
- Raccourcis 1, 5, 10, 25 gardés dans la feuille « Quantité » (ta décision).
- Une seule colonne quand le texte agrandi couperait les mots.

**Défauts corrigés**

- Vendre ne savait pas que le clavier était ouvert (signalé en P3) : `KeyboardBuilder` l'écoute.
- Trouvé sur l'iPhone simulé, dans une première version de cette phase : la barre du panier ne revenait pas après l'ouverture de la caisse.
- Vendre en paysage sur téléphone montrait une seule rangée (signalé en P3) : le panier est maintenant à droite.

**Fluidité, 1 000 produits** : app compilée en mode profil sur un Mac M4, pas sur un téléphone. Une image doit être prête en 16,7 ms.

| Geste | Calcul, pire cas | Dessin, pire cas | Images en retard |
|---|---|---|---|
| Défiler la grille (560 images) | 4,9 ms | 9,7 ms | 0 |
| Défiler la liste (560 images) | 5,3 ms | 4,9 ms | 0 |
| Sauter loin dans la liste | 12,6 ms | 2,5 ms | 0 |
| Passer 6 fois de la grille à la liste | 15,8 ms | 2,4 ms | 0 |

Avant correction, le passage de la grille à la liste montait à 44 ms : les hauteurs déjà mesurées sont maintenant gardées. Un téléphone d'entrée de gamme est bien plus lent qu'un M4 : à mesurer sur un vrai Android.

**Tests existants modifiés**, car ils décrivaient l'ancien écran : `sales_new_sale_page`, `sales_product_browser`. Ajoutés : `sales_catalog_view` (1 000 produits, position gardée, rien ne dépasse de 320 à 600 de large et de 100 à 200 %), `sales_scanner_page`, `sales_golden` (27 images avec le scanner), `sales_catalog_layout_preference`, `catalog_product_pictogram`, `core_measure_label`, `core_keyboard_builder`.

**Vérifié**

- 1 548 tests réussis, aucun échec. Analyse et format sans remarque.
- 227 captures de tous les écrans comparées à la P5, avant les derniers réglages de Vendre : hors de Vendre, seuls changent l'image des produits, la loupe de recherche, le signe « − », le bouton des écrans vides, et « matin » / « après-midi » selon l'heure.
- iPhone 18 Pro simulé (iOS 27), 1 000 produits, parcours joué par un robot : caisse fermée, ouverture, limite de stock, défilement, liste, rotation, recherche, « Créer », quantité, caméra refusée. Réussi.

**Non fait ou non vérifié**

- Panier dépliable sans quitter le catalogue : F-01. Le chevron ouvre l'écran Encaisser, comme avant.
- Lecture d'un vrai code-barres et lampe : le simulateur n'a pas de caméra.
- Android, iPad et iPhone réels.

**Déjà présent, non corrigé** : le message « Caisse ouverte. Vous pouvez encaisser. » couvre le bouton « Encaisser » quelques secondes.

**Alerte de débogage déjà présente, non corrigée** : à l'ouverture du scanner, `mobile_scanner` prévient le bouton « Lampe » pendant la construction de l'écran. Sans effet dans l'app publiée.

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
- Dessins des produits dans les alertes : faits en P6a (A-05).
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
| Dans Vendre et Stock, la page ne sait pas que le clavier est ouvert : la barre du panier et « Nouveau produit » restent affichés pendant la recherche, alors que le code veut les masquer | Corrigé dans Vendre (P6a) et Stock (P7) |
| Les textes de Flutter (calendrier, menus du système) sont en anglais : l'app ne charge pas `flutter_localizations` | À décider |
| Vendre en paysage sur téléphone : une seule rangée de produits visible, tant que le panier n'est pas à droite | Corrigé (P6a) |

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

**Coupures de texte déjà présentes avant P1**, à traiter avec leur écran : « Mobile mo… » et « Touchez pour m… » à l'encaissement (P6b), « Propriétai-re » au déverrouillage (P4), « Vente n° 1… » (P8), « En attente d'… » dans l'équipe (corrigé en P10).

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
