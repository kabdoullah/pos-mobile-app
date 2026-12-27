# Plan de stabilisation de Ma Caisse

Audit technique du 26 décembre 2026, app 1.8.1 (17), code de `main` (880a96c). Chaque phase attend une validation. **Phase 1 validée** le 27 décembre, en trois commits locaux sur `fix/phase-1-navigation-reseau`. **Phase 2 validée** le 27 décembre : app en deux commits locaux sur `fix/phase-2-inscription` ; serveur fusionné dans `develop` (PR n° 57) et déployé sur le serveur de test. **Phase 3 validée** le 27 décembre : app en six commits locaux sur `fix/phase-3-clarte` (partie de la phase 1) ; serveur fusionné dans `develop` (PR n° 58) et en place sur le serveur de test. **Phase 4 corrigée** le 27 décembre : un commit local sur `fix/phase-4-ipad` ; passage à l'iPad accepté. Essai sur un vrai iPad à faire. **Tout est fusionné dans `main` le 27 décembre** (n° 60 à 64, version 1.9.0+18) et le serveur de production est à jour (b9c30cf). Captures iPad 13" prêtes. Reste : essai sur un vrai iPad (TestFlight), publication.

Constats d'origine et images : `UX-AUDIT-TUTORIEL.md`. Sujets laissés à la refonte (dont UX-06 et UX-11) : `UX-BACKLOG.md`.

## 1. Vue d'ensemble

**Prouvé** : reproduit par un test ou mesuré. **Lu** : la cause est visible dans le code et le symptôme observé sur le téléphone. **Supposé** : à confirmer.

| N° | Anomalie | Phase | Cause | Statut |
|---|---|---|---|---|
| UX-07 | Retour ferme l'app après une vente | 1 | Prouvé | Corrigé, vérifié par test ; téléphone : voir « Phase 1 » |
| UX-02 | Panne de réseau mal expliquée | 1 | Prouvé | Corrigé, vérifié par test ; téléphone : voir « Phase 1 » |
| **N-1** | L'app affiche « Synchronisé » alors que le serveur est injoignable | 1 | Prouvé | Corrigé, vérifié par test ; téléphone : voir « Phase 1 » |
| **N-2** | Une vente créée pendant une synchro n'est pas envoyée à la suite | 1 | Prouvé | Corrigé, vérifié par test ; téléphone : voir « Phase 1 » |
| UX-01 | Mot de passe redemandé après le premier PIN | 2 | Lu | Corrigé, vérifié par test et sur le Redmi (27 décembre) |
| UX-03 | Retour ferme l'app pendant l'inscription | 2 | Prouvé (étape 2, et étape 3 après un redémarrage) | Corrigé, vérifié par test et sur le Redmi (27 décembre) |
| UX-08 | « En attente de synchro » affiché en ligne, phrase coupée | 3 | Lu | Corrigé, vérifié par test et sur le Redmi (27 décembre) |
| UX-09 | Ancienne recherche conservée dans l'Historique | 3 | Lu | Corrigé, vérifié par test et sur le Redmi (27 décembre) |
| **N-3** | Après minuit, « Aujourd'hui » reste sur la veille | 3 | Prouvé par test | Corrigé, vérifié par test |
| UX-10 | « Accès Bluetooth refusé » sans demande préalable | 3 | Prouvé | Corrigé, vérifié par test et sur le Redmi (27 décembre) |
| UX-05 | Stock de départ nommé « Modification du produit » | 3 | Lu | Corrigé, vérifié par test et sur le Redmi (27 décembre) |
| UX-04 | Logo remplacé par un carré vide | 3 | Lu | Corrigé, vérifié par test et sur le Redmi (27 décembre) |
| UX-12 | L'app n'occupe pas tout l'écran d'une tablette | 4 | iPad : Prouvé. Android : non reproduit | Corrigé, vérifié sur simulateurs iPad ; vrai iPad à faire |

Aucune anomalie n'est déjà corrigée dans `main`.

## 2. Phase 1 : navigation et réseau

### UX-07 : Retour ferme l'app après une vente

**Cause.** Sur Android récent, Flutter annonce au système s'il veut gérer le bouton Retour. La dernière annonce reçue gagne. L'écran Encaisser est sur le navigateur racine, la feuille « Vente enregistrée » s'ouvre sur le navigateur de l'onglet Vendre. La feuille annonce « je gère », puis la fermeture de l'écran Encaisser annonce « rien à gérer ». Android ferme alors l'app sans prévenir Flutter.

**Preuve.** Test avec la même structure de navigation que l'app :

| Situation | Dernière annonce |
|---|---|
| Après un encaissement, feuille dans l'onglet (code actuel) | `false` : Android ferme l'app |
| Même feuille, sans encaissement juste avant | `true` |
| Après un encaissement, feuille sur le navigateur racine | `true` |

Si l'événement parvient à Flutter, la feuille se ferme normalement : seule l'annonce est fausse.

**Correction.** Ouvrir la feuille sur le navigateur racine (`useRootNavigator: true`). Conséquence visible : elle couvre aussi la barre d'onglets, qu'on ne peut plus toucher tant que la feuille est ouverte.

**Fichiers.** `sale_confirmation_sheet.dart`, et contrôle des autres `showModalBottomSheet` ouverts juste après la fermeture d'un écran plein.

**Risques.** Feuille WhatsApp et « Configurer l'imprimante » ouvertes depuis la confirmation ; verrouillage de session pendant que la feuille est ouverte.

**Acceptation.** 10 ventes suivies de Retour : l'app reste ouverte 10 fois sur 10 sur Vendre, la vente est dans l'Historique, le PIN n'est pas redemandé.

**Tests.** Test de régression sur la dernière annonce envoyée à Android ; 10 ventes sur le téléphone.

**Reste à vérifier sur le téléphone.** Pourquoi le PIN est redemandé (app détruite ou mise en arrière-plan).

### UX-02 : panne de réseau mal expliquée

**Cause.** `parseException` regroupe toutes les pannes sans réponse sous « Pas de connexion internet ». Mesures avec Dio :

| Situation | Ce que Dio renvoie | Message actuel |
|---|---|---|
| Nom du serveur introuvable (DNS) | `connectionError`, « Failed host lookup » | Pas de connexion internet |
| Serveur qui refuse la connexion | `connectionError`, « Connection refused » | Pas de connexion internet |
| Serveur muet | `connectionTimeout` | Le serveur démarre, cela peut prendre une minute |
| Réponse qui n'arrive pas | `receiveTimeout` | Le serveur démarre, cela peut prendre une minute |

- « Le serveur démarre » date de l'ancien hébergement et n'est plus vrai.
- L'attente de connexion est de 30 s, au-delà des 15 s demandées.
- « En ligne » signifie seulement qu'un Wi-Fi ou un réseau mobile est actif, pas que le serveur répond.
- Le blocage de déconnexion a un texte fixe : « Connectez-vous à internet ».

**Correction.** Garder le type `ConnectionException` (le PIN hors ligne en dépend) et lui ajouter une cause :

| Cause | Message proposé |
|---|---|
| Aucun réseau | Pas de connexion internet. Activez le Wi-Fi ou les données mobiles. |
| Nom introuvable, ou connexion pas ouverte en 12 s | Serveur Ma Caisse introuvable sur ce réseau. Essayez un autre Wi-Fi ou les données mobiles. |
| Serveur injoignable | Le serveur Ma Caisse ne répond pas. Réessayez dans quelques minutes. |
| Réponse trop longue (90 s) | La connexion est trop lente. Réessayez ou changez de réseau. |

Quand des opérations attendent : « Vos ventes restent enregistrées sur ce téléphone. » L'attente de connexion passe à 12 s ; celle de la réponse reste à 90 s (envoi de photos sur réseau lent). Une synchro s'arrête à la première panne de connexion au lieu d'enchaîner les attentes.

**Limite connue.** Un Wi-Fi sans accès à Internet donne la même erreur que « nom introuvable ». Le message proposé reste juste dans les deux cas.

**Fichiers.** `api_exception.dart`, `error_mapper.dart`, `config.dart`, `push_service.dart`, `pull_service.dart`, `sync_orchestrator.dart`, `sync_status_page.dart`, `settings_page.dart`, `cash_logout_guard.dart`, `docs/error-mapping.md`.

**Risques.** Ouverture hors ligne avec le PIN, renouvellement de session, réseaux très lents avec 12 s.

**Acceptation.** Internet actif et serveur introuvable : message en moins de 15 s, sans demander de se connecter à Internet, avec une action. Aucune vente perdue ni en double après le retour du serveur.

**Tests.** Un test par cause ; PIN hors ligne ; vente hors ligne puis retour du réseau ; sur le téléphone, DNS bloqué puis rétabli.

### N-1 : « Synchronisé » alors que rien n'est parti

**Cause.** L'envoi et la récupération attrapent leurs propres erreurs. `pullChanges` renvoie `false`, que l'orchestrateur ignore. Il termine donc par un succès et met à jour l'heure de synchro.

**Preuve.** Avec une récupération en échec, l'état final est `SyncStatusIdle` avec l'heure du moment, et non `SyncStatusError`.

**Impact.** « Synchroniser maintenant » peut répondre « Tout est synchronisé » alors que des ventes attendent. Elles ne sont pas perdues : elles restent en file et sont réessayées.

**Correction.** Remonter le résultat et sa cause jusqu'à `SyncStatusError`, et n'afficher « Tout est synchronisé » que si la file est vide. À faire avec UX-02 : sans cela, ses messages ne s'afficheraient jamais pendant une synchro.

### N-2 : demande de synchro ignorée

**Cause.** Une demande faite pendant une synchro est abandonnée. Si la vente arrive après la lecture de la file, elle attend le passage suivant, jusqu'à 5 minutes.

**Preuve.** Deux demandes, dont une pendant la récupération : un seul envoi.

**Correction.** Mémoriser la demande et relancer **un seul** cycle à la fin. Les envois simultanés restent interdits. L'identifiant unique de chaque vente évite déjà les doublons côté serveur.

### Phase 1 : ce qui a été fait

- **UX-07** : feuille ouverte sur le navigateur racine. Les autres feuilles de l'app ont été passées en revue : aucune ne s'ouvre dans un onglet juste après la fermeture d'un écran plein.
- **UX-02** : quatre causes, quatre messages ; attente de connexion à 12 s. Le cas « aucun réseau » est reconnu par `OfflineCauseInterceptor`, car Dio renvoie la même erreur que pour un nom introuvable. Le blocage de déconnexion ne dit plus « Connectez-vous à internet ».
- **N-1** : l'échec et sa cause remontent jusqu'à Paramètres et à la page « Synchronisation ». « Tout est synchronisé » n'apparaît que si la file est vide.
- **N-2** : un seul nouveau passage à la fin de la synchro en cours, sauf si elle échoue. Une demande arrivée avant la lecture de la file n'en déclenche pas.

**Comportement modifié.** Quand la connexion ne s'ouvre pas, l'envoi s'arrête à la première requête ; avant, il essayait aussi les suivantes. Une réponse perdue ou une connexion coupée en route n'arrête pas le reste de la file. Dix tests existants (caisse et événements) ont été adaptés à ce choix, en gardant leurs vérifications : entrée gardée en file, essais comptés, ordre de la caisse.

**Limite.** Une erreur du serveur (5xx) sur une seule vente ne fait pas échouer la synchro : la vente reste en file et l'app affiche qu'il reste des envois, sans la cause.

**Vérifié sur le Redmi** (Ma Caisse Dev, serveur de test, 26 décembre) :

| Essai | Résultat |
|---|---|
| Ancienne version, vente puis Retour | L'app se ferme : Android détruit l'écran (`onDestroy`). La session en mémoire est perdue, d'où le PIN redemandé |
| Nouvelle version, 10 ventes puis Retour | 10 sur 10 : l'app reste sur Vendre, sans PIN |
| Mode avion, vente, retour du réseau | Envoyée seule en moins de 9 s |
| DNS de la box (ne connaît pas le serveur) | « Serveur Ma Caisse introuvable sur ce réseau… », entre 12 et 14,6 s |
| Clôture en attente, puis déconnexion | Blocage sans « Connectez-vous à internet » |
| Retour du DNS | Vente et clôture envoyées. 19 ventes, numéros 1 à 19, caisse sans écart |

**Trouvé pendant ces essais.** Sur le téléphone, la box met 6 à 12 s à dire que le nom est inconnu, au lieu de répondre tout de suite comme sur le Mac. Le délai de connexion passait donc pour « trop lente » : il compte maintenant comme « serveur introuvable ».

**Non essayé sur le téléphone** : N-2 (vente pendant une synchro) et l'ouverture hors ligne avec le PIN, couverts par les tests ; un retour d'articles ou une impression.

## 3. Phase 2 : inscription

### UX-01 : mot de passe redemandé après le premier PIN

**Cause.** Le serveur exige une preuve de mot de passe récente pour créer le premier PIN (ADR-0020, point 6). L'app l'obtient à l'inscription, mais la garde 5 minutes et en mémoire. Elle la perd si l'app est fermée, si l'inscription dure, ou si sa demande échoue (échec noté dans le journal, invisible à l'écran).

**Solutions comparées**

| Solution | Avis |
|---|---|
| **A. Autorisation réservée au premier PIN**, donnée par le serveur à la connexion par mot de passe | **Recommandée** |
| B. Accepter tout appareil enregistré tant qu'aucun PIN n'existe | Plus simple, mais une session volée ou ancienne suffirait, sans aucune preuve de mot de passe |
| C. Allonger la preuve actuelle | Écartée : elle permet aussi de révoquer un appareil ou de gérer les employés |
| D. Garder le mot de passe sur le téléphone | Écartée : dangereux |

**Fonctionnement de A**

- `POST /auth/login` renvoie un champ facultatif `first_pin_token`, seulement si le propriétaire n'a pas encore de PIN. L'inscription passe déjà par cet appel.
- Il est lié au compte, à l'appareil et au membre, et dure 24 h.
- Il n'est accepté que par `POST /members/me/pin/initialize`. Partout ailleurs, il est refusé.
- Il ne sert plus dès qu'un PIN existe : l'écriture serveur vérifie déjà `pin_hash IS NULL`, en une seule opération.
- Il est refusé après un changement de mot de passe ou le retrait de l'appareil.
- L'app le garde dans le stockage sécurisé, et l'efface dès que le PIN est créé ou à la déconnexion.
- Autorisation absente ou expirée : l'app redemande le mot de passe, comme aujourd'hui.

**Inchangé.** Changer un PIN, PIN oublié, employés, retrait d'appareil : mêmes protections.

**Risque accepté.** Pendant 24 h au plus, une personne qui a le téléphone **déjà connecté** et sans PIN peut en choisir un. Le propriétaire peut le remplacer avec son mot de passe.

**Compatibilité.** Les apps publiées ignorent le nouveau champ. La nouvelle app fonctionne avec l'ancien serveur, en redemandant le mot de passe. Pas de migration de base. Le serveur se déploie avant l'app.

**Fichiers.** Serveur : `core/security.py`, `core/dependencies.py`, `auth/service.py`, `auth/schemas.py`, `members/router.py`, un nouvel ADR. App : `auth_repository_impl.dart`, `auth_providers.dart`, `pin_setup_page.dart`, stockage sécurisé.

**Acceptation.** Le mot de passe n'est jamais redemandé pendant une inscription, même après une fermeture de l'app ou 30 minutes. Il l'est toujours pour remplacer un PIN existant.

**Tests serveur.** Autorisation d'un autre compte, d'un autre appareil ou d'un autre membre, expirée, réutilisée, présentée à une autre route, après changement de mot de passe, après retrait de l'appareil ; employé refusé ; isolation entre boutiques.

### UX-03 : Retour ferme l'app pendant l'inscription

**Cause.** L'écran « Configurez votre boutique » n'intercepte pas Retour. À l'étape 3, l'interception disparaît après un redémarrage de l'app, car l'information « on peut revenir à la boutique » n'est qu'en mémoire.

**Preuve.** Étape 1 : Retour intercepté. Étape 2 : non. Étape 3 : intercepté. Étape 3 après redémarrage : non.

**Correction.** Aux étapes 2 et 3, demander : « Quitter l'inscription ? Votre compte est déjà créé. Vous reprendrez à cette étape. » avec « Continuer » et « Quitter ». L'étape 3 garde son retour vers la boutique quand il est possible.

**Limite.** Le texte tapé à l'étape 2 mais non validé n'est pas conservé après avoir quitté.

**Fichiers.** `store_setup_page.dart`, `pin_setup_page.dart`. Le mode « modifier ma boutique » des Paramètres ne change pas.

**Acceptation.** Aux étapes 2 et 3, Retour ne ferme jamais l'app sans confirmation, et l'inscription reprend à la bonne étape.

### Phase 2 : ce qui a été fait

- **UX-03** : aux étapes 2 et 3, Retour demande « Quitter l'inscription ? » (« Quitter » ou « Continuer ») ; un second Retour ferme la question, pas l'app. Le remplacement d'un PIN oublié et « Modifier ma boutique » ne changent pas.
- **UX-01, serveur** : solution A, validée le 27 décembre et décrite dans l'ADR-0022. Autorisation de 24 h, en-tête `X-First-Pin-Token`, acceptée par une seule route. Pas de migration.
- **UX-01, app** : autorisation gardée dans le stockage sécurisé ; effacée quand un PIN existe, quand le serveur la refuse, à la déconnexion et au retrait de l'appareil. Une panne de réseau ne l'efface pas.

**Vérifié en local** (vrai code de l'app, vrai serveur, base jetable) : inscription, deux fermetures de l'app, jeton d'accès invalide, puis PIN.

| Serveur | Résultat |
|---|---|
| Nouveau | PIN créé sans mot de passe ; un remplacement du PIN le demande toujours |
| Actuel (`develop`) | Mot de passe demandé une fois après la reprise, comme aujourd'hui |

**Vérifié sur le Redmi le 27 décembre** (Ma Caisse Dev, phases 1 et 2 réunies, serveur de test, nouveau compte de test) :

- Étape 2 : Retour pose la question, un second Retour la ferme, « Continuer » reste, « Quitter » ferme l'app et l'étape 2 revient à la réouverture.
- Étape 3 : Retour revient à la boutique ; après un arrêt forcé, il pose la question.
- Arrêt forcé aux étapes 2 et 3 : l'inscription reprend à la bonne étape.
- PIN créé après cet arrêt forcé : mot de passe non demandé (constaté par le propriétaire).

**Limites** : un texte tapé à l'étape 2 mais pas validé n'est pas gardé si l'app est fermée. L'expiration après 24 h est vérifiée par test seulement.

**Mise en production** : serveur d'abord, puis app. Avec un serveur plus ancien, l'app demande le mot de passe comme avant.

## 4. Phase 3 : clarté

### UX-08 : état de synchro après une vente

**Cause.** La feuille ne regarde que le numéro de reçu. Synchro en cours, hors ligne et échec donnent le même texte orange, limité à une ligne.

**Correction**

| Situation | Texte | Ton |
|---|---|---|
| En ligne, envoi en cours | Numéro du reçu en cours… | Neutre |
| Hors ligne | Reçu numéroté dès le retour d'Internet | Attention |
| En ligne, envoi échoué | Vente enregistrée ici. Envoi réessayé automatiquement. | Attention |
| Refusée par le serveur | Vente refusée par le serveur. Voir « Opérations refusées ». | Erreur |

Le texte peut passer à la ligne sur cette feuille. Le numéro reste attribué par le serveur, jamais inventé. **Dépend de N-1** : sans lui, un échec passe pour un succès.

**Fichiers.** `sale_confirmation_sheet.dart`, `StatusIndicator` (option), `sales_history_page.dart`.

**Acceptation.** En ligne, pas de message orange pendant les 5 premières secondes. Hors ligne, phrase entière à 360 dp.

### UX-09 et N-3 : Historique

**Cause.** Les onglets restent en mémoire, donc la recherche aussi. De même, la période « Aujourd'hui » est calculée une seule fois : si l'app reste ouverte après minuit, elle montre la veille et cache les nouvelles ventes.

**Correction.** Effacer la recherche quand on quitte l'onglet. Ouvrir une vente puis revenir ne change pas d'onglet : la recherche est alors gardée. La période choisie reste, mais ses dates sont recalculées au changement de jour (`todayProvider` existe déjà).

**Fichiers.** `sales_history_page.dart`, `main_shell.dart`.

**Acceptation.** Après une recherche, une nouvelle vente est visible au retour dans l'Historique, sans geste. Recherche → détail → retour : recherche conservée.

### UX-10 : autorisation Bluetooth

**Cause.** L'écran ne connaît que « accordé » ou non. Android répond « refusé » même si rien n'a été demandé. Sur le téléphone, le système n'a enregistré aucune réponse de l'utilisateur à cette autorisation, alors que l'écran dit « refusé ».

La lecture du statut ne signale jamais un refus définitif sur Android ; seule une demande le révèle.

**Correction.** Noter qu'une demande a été faite, et afficher quatre états :

| État | Titre | Action |
|---|---|---|
| Jamais demandé | Connectez votre imprimante | Autoriser le Bluetooth |
| Refusé | Accès Bluetooth refusé | Réessayer |
| Refusé définitivement | Accès Bluetooth bloqué | Ouvrir les réglages |
| Accordé | Liste des imprimantes | – |

L'état est relu au retour des réglages. L'app n'ouvre plus les réglages d'elle-même. Aucune dépendance ajoutée.

**Fichiers.** `bluetooth_setup_page.dart`, une préférence locale.

**Acceptation.** « Refusé » n'apparaît qu'après un vrai refus. Autoriser dans les réglages puis revenir affiche la liste.

### UX-05 : stock de départ

**Cause.** Le serveur enregistre le stock de création avec le même motif qu'une modification (`catalog_update`). L'app ne peut pas les distinguer.

**Solutions comparées**

| Solution | Avis |
|---|---|
| **Champ facultatif `is_initial` calculé par le serveur** | **Recommandée** : pas de migration, vaut aussi pour l'historique existant, ignoré par les anciennes apps |
| Nouveau motif en base | Écartée : les apps publiées ne connaissent pas cette valeur, et l'historique est non modifiable |
| Deviner dans l'app | Écartée : un vrai passage de 0 à 24 serait mal nommé |

**Règle.** Motif `catalog_update`, quantité égale au stock obtenu, et aucun mouvement plus ancien pour ce produit. L'index nécessaire existe déjà. Aucun effet sur les quantités ni sur la synchro.

**Fichiers.** Serveur : `inventory/schemas.py`, `inventory/repository.py`, `inventory/service.py`. App : DTO, entité, conversion, `stock_movement_tile.dart`.

**Acceptation.** Produit créé avec 24 : « Stock de départ ». Modification ensuite : « Modification du produit ». Produit créé à 0 puis passé à 24 : le second garde son libellé.

### UX-04 : logo

**Cause.** L'écran dessine un carré de couleur vide, sans image.

**Correction.** Ajouter une copie réduite de l'icône officielle (`assets/launcher_icons/icon_ios.png`) dans `assets/images/` et l'afficher. L'icône a son propre fond : elle convient en clair et en sombre. L'écran « Nouveau mot de passe » en profite aussi.

Les fichiers `logo_a_boutique_coin*.svg`, supprimés dans la copie de travail, sont l'ancien logo : le code ne les utilise pas.

**Fichiers.** `auth_layout.dart`, une image.

**Acceptation.** Même icône que sur le Play Store à côté de « Ma Caisse », en clair et en sombre.

### Phase 3 : ce qui a été fait

- **UX-04** : l'icône de l'app (`assets/images/app_icon.png`, copie réduite de l'icône officielle) remplace le carré vide.
- **UX-05** : le serveur calcule `is_initial` à la lecture (ADR-0007 complété, pas de migration) ; l'app affiche « Stock de départ ». Avec un serveur plus ancien, le libellé actuel reste. Un produit créé sans stock puis renseigné plus tard affiche aussi « Stock de départ » pour ce premier stock.
- **UX-08** : quatre messages, phrase entière. En plus du plan : une synchro terminée qui n'a pas pris la vente affiche « Envoi réessayé automatiquement », et un employé lit « Prévenez le propriétaire » au lieu de « Voir « Opérations refusées » », qu'il ne peut pas ouvrir.
- **UX-09** : quitter l'onglet efface la recherche ; ouvrir une vente la garde. La période choisie reste.
- **N-3** : confirmé par test, puis corrigé ; les périodes suivent le changement de jour.
- **UX-10** : le dernier refus est mémorisé sur le téléphone ; il est oublié dès que l'autorisation est donnée.

**Non changé** : les listes (Accueil, Historique, détail d'une vente) gardent « En attente de synchro ». Ce terme sert dans une dizaine d'écrans, caisse et retours compris : à traiter dans la refonte.

**Essai sur le Redmi, phases 1 à 3 réunies**

| Essai | Résultat |
|---|---|
| Bluetooth : première visite, deux refus, autorisation dans les réglages | « Connectez votre imprimante », « refusé », « bloqué », puis liste des imprimantes au retour |
| Produit créé avec 24 en stock | Ancien libellé avec l'ancien serveur, « Stock de départ » après sa mise à jour |
| Vente en ligne | « Numéro du reçu en cours… », puis reçu n° 1 en moins d'une seconde |
| Vente hors ligne | « Reçu numéroté dès le retour d'Internet », puis n° 2 après le retour du Wi-Fi |
| Recherche « 9999 », vente, retour dans l'Historique | Recherche effacée, nouvelle vente visible ; recherche gardée après l'ouverture d'une vente |
| Stock et caisse | 24, 23, 22 ; 2 ventes, 3 000 FCFA, écart 0 |
| Déconnexion | Icône de l'app sur l'écran de connexion |

Vérifiés par test seulement : passage de minuit, envoi échoué, vente refusée par le serveur.

## 5. Phase 4 : tablette (UX-12)

UX-12 vient de la mission : il n'y a ni image ni modèle de tablette dans l'audit.

**iPad.** L'app est déclarée « iPhone uniquement » (`TARGETED_DEVICE_FAMILY = 1`, choix du 17 octobre 2026). iPadOS l'ouvre donc dans une fenêtre de la taille d'un iPhone, avec le fond d'écran autour.

**Preuve** (simulateurs iPad, écran de connexion) :

| Essai | Résultat |
|---|---|
| Version actuelle, iPad mini | Fenêtre étroite |
| Version déclarée pour iPad, sur un iPad qui n'a jamais eu l'app | Tout l'écran |
| Version déclarée pour iPad, sur l'iPad mini qui avait la version actuelle | Fenêtre toujours étroite, même après désinstallation et redémarrage |

Explication probable du dernier cas : iPadOS garde la taille de fenêtre de chaque app. Les clients déjà installés devraient alors agrandir la fenêtre une fois. À vérifier sur un vrai iPad.

**Android.** Aucune cause trouvée : pas d'orientation imposée, pas de limite de taille dans le manifeste. Le système la déclare redimensionnable. Les écrans principaux testés en 800×1280 et 1280×800 n'ont aucun débordement.

**Largeur limitée volontairement.** Connexion, inscription et PIN ont un contenu centré de 480 dp. C'est une largeur de lecture, sur un fond qui occupe tout l'écran. Proposition : la garder.

**Correction iPad.** Passer à `TARGETED_DEVICE_FAMILY = "1,2"`, puis vérifier zones système, rotation et fenêtres partagées.

**Conséquences à valider avant.** Apple demandera des captures iPad et testera l'app sur iPad. Une fois publiée pour iPad, l'app ne peut plus redevenir « iPhone uniquement ».

**Fait le 27 décembre** (branche locale `fix/phase-4-ipad`) : réglage appliqué, `README.md` et `docs/release-ios.md` complétés.

| Essai | Résultat |
|---|---|
| iPad 13", app jamais installée | Plein écran, portrait et paysage |
| iPad mini, ancienne version déjà installée | Fenêtre étroite au premier lancement ; plein écran après un double appui sur le bandeau du haut, retenu après relance et en paysage |
| 427 tests d'écran relancés en 744×1133 et 1376×1032 | Tous réussis |
| Partage (PDF, CSV) | Géré par `share_plus` 13.3.1 sans changement ; lu dans le code, pas essayé |

Connexion, création du PIN et vente complète vérifiées sur le simulateur iPad 13". Captures dans `store-assets/screenshots/ios/ipad-13/`.

Reste à faire : essai sur un vrai iPad, dont l'impression, le partage du PDF et le scanner.

**Acceptation.** Sur la tablette concernée, l'app occupe toute la surface utile en portrait et en paysage, sans débordement. Rien ne change sur smartphone.

## 6. Ordre et dépendances

1. **Phase 1** : UX-07 (indépendant), puis N-1 et UX-02 ensemble, puis N-2.
2. **Phase 2** : UX-03 (indépendant), puis UX-01 serveur, puis UX-01 app.
3. **Phase 3** : UX-04, UX-09 et N-3, UX-10 (indépendants) ; UX-08 après la phase 1 ; UX-05 serveur, puis app.
4. **Phase 4** : UX-12, une fois la tablette connue.

## 7. Branches et livraison

- App : une branche par phase depuis `origin/main`, dans une copie de travail séparée (`git worktree`). Les fichiers en cours (tutoriel, logos supprimés) ne sont pas touchés.
  - `fix/phase-1-navigation-reseau`, `fix/phase-2-inscription`, `fix/phase-3-clarte`, `fix/phase-4-tablette`
- Serveur : depuis `origin/develop`, une branche par sujet : `feat/premier-pin-inscription`, `feat/mouvement-stock-initial`.
- Un commit par anomalie, avec son test. Aucun commit, push ou merge sans accord.
- Fusionner dans `develop` déploie automatiquement le serveur de test. La production reste une action manuelle du propriétaire.
- Serveur d'abord, app ensuite. `MIN_APP_BUILD` n'a pas besoin de changer pour ces corrections.

## 8. Contrôles à la fin de chaque phase

- Test qui échoue avant la correction et passe après.
- `make format`, `flutter analyze --fatal-infos` et toute la suite de tests, avec Flutter 3.44.
- Serveur : toute la suite, avec PostgreSQL (Docker, éteint pendant l'audit).
- Sur le Redmi, avec Ma Caisse Dev et le serveur de test : vente en ligne et hors ligne, reprise de synchro, stock. Le propriétaire saisit lui-même PIN et mots de passe.
- Mise à jour de `UX-AUDIT-TUTORIEL.md` et de ce plan.

**Base de référence du 26 décembre.** App : 1 148 tests réussis sur 1 148, analyse de `lib` sans remarque. Serveur : tests non lancés.

**Après la phase 1.** App : 1 167 tests réussis sur 1 167, `flutter analyze --fatal-infos` sans remarque. Serveur non modifié.

**Après la phase 2** (branche partie de `main`, sans la phase 1). App : 1 168 tests réussis sur 1 168, analyse sans remarque. Serveur : 698 tests réussis sur 698 (687 avant), ruff et mypy sans remarque. Phases 1 et 2 réunies : 1 187 tests réussis sur 1 187.

## 9. Limites de cet audit

- Aucune vente refaite sur le téléphone : l'app était sur l'écran du PIN. UX-07 est prouvé par test, et à confirmer sur l'appareil avant correction.
- Pannes réseau mesurées sur Mac, pas sur Android.
- Aucune vraie tablette testée. Sur iPad simulé, seul l'écran de connexion a été vu.
- Les reproductions ont été faites dans une copie jetable, hors du dépôt.
- `CLAUDE.md` dit que l'app de développement utilise le serveur de production ; `lib/main.dart` utilise en fait le serveur de test. Corrigé en phase 1, avec les commentaires sur l'ancien hébergement Render.
