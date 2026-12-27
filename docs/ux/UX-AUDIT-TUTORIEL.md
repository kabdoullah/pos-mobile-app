# Audit UX pendant les captures du tutoriel

Ma Caisse Dev 1.8.1 (17), serveur de test, Redmi Note 12 Pro+ (Android 14). Commencé le 26 décembre 2026, complété chapitre par chapitre.
**Observé** : vu sur le téléphone. **Hypothèse** : à vérifier auprès de commerçants. Aucun code n'est modifié pendant cet audit.

| N° | Écran | Problème | Gravité | Statut |
|---|---|---|---|---|
| UX-01 | Création du PIN | Le mot de passe est redemandé après le PIN | Moyenne | Corrigé et vérifié sur le Redmi (27 décembre), non publié |
| UX-02 | Synchronisation, déconnexion | « Connectez-vous à internet » alors que le téléphone est connecté | Élevée | Corrigé et vérifié sur le Redmi (26 décembre), non publié |
| UX-03 | Inscription, étape 2 | Le bouton « Retour » du téléphone ferme l'app | Moyenne | Corrigé et vérifié sur le Redmi (27 décembre), non publié |
| UX-04 | Connexion | Le logo est un carré vide | Faible | Corrigé, vérifié sur le Redmi (27 décembre), non publié |
| UX-05 | Fiche produit, mouvements | Le stock de départ s'appelle « Modification du produit » | Faible | Corrigé, vérifié sur le Redmi (27 décembre), non publié |
| UX-06 | Stock | Les catégories sont cachées dans le menu ⋮ | Faible | Emplacement observé, gêne supposée |
| UX-07 | Vente enregistrée | « Retour » ferme l'app et le PIN est redemandé | Élevée | Corrigé et vérifié sur le Redmi (26 décembre), non publié |
| UX-08 | Vente enregistrée | « En attente de synchro » affiché en ligne, phrase coupée | Faible | Corrigé, vérifié sur le Redmi (27 décembre), non publié |
| UX-09 | Historique | L'ancienne recherche reste active et cache les nouvelles ventes | Moyenne | Corrigé, vérifié sur le Redmi (27 décembre), non publié |
| UX-10 | Imprimante | « Accès Bluetooth refusé » alors que rien n'a été demandé | Moyenne | Corrigé, vérifié sur le Redmi (27 décembre), non publié |
| UX-11 | Détail d'une vente | « Retourner des articles » est tout en bas de la page | Moyenne | Emplacement observé, gêne supposée |

## UX-01 : mot de passe redemandé après le PIN

- **Écran** : « Créez un code PIN » (étape 3 sur 3), feuille « Confirmez avec votre mot de passe ».
- **Image** : aucune, la saisie des secrets n'est pas filmée.
- **Problème** : le commerçant vient de choisir son mot de passe, puis son PIN deux fois ; l'app redemande le mot de passe.
- **Cause** : le mot de passe tapé à l'inscription reste valable 5 minutes, en mémoire (`Auth._prepareStepUp`, `StepUpSession`). Il est redemandé si l'app a été fermée entre-temps, si l'inscription dure plus de 5 minutes, ou si cette vérification a échoué sans message. Pendant la capture, l'app avait été fermée par « Retour » (UX-03).
- **Impact** : quatrième saisie d'un secret avant la première vente ; peut faire croire à une erreur ou faire abandonner.
- **Décision du propriétaire du produit (26 décembre 2026)** : à retirer.
- **Proposition** : ne plus demander le mot de passe pour le **premier** PIN d'une inscription en cours. Le serveur l'exige aujourd'hui : il faut donc aussi une évolution côté serveur, par exemple une autorisation limitée à ce premier PIN, valable le temps de l'inscription. Garder le mot de passe pour changer un PIN existant ou en cas de PIN oublié.
- **Critère d'acceptation** : sur une inscription, le mot de passe n'est jamais redemandé, même après une fermeture de l'app ou 30 minutes d'attente ; il l'est toujours pour remplacer un PIN existant.

## UX-02 : panne de réseau mal expliquée

- **Écran** : « Déconnexion impossible pour l'instant » et Paramètres → « Synchronisation ».
- **Image** : aucune, constaté hors capture (texte relevé à l'écran).
- **Problème** : le DNS du Wi-Fi ne trouvait pas l'adresse du serveur. L'app disait « Connectez-vous à internet, puis réessayez », alors que le téléphone était connecté, et restait à « 1 modification en attente ».
- **Impact** : le commerçant ne sait pas quoi faire et croit l'app lente. Ses ventes restent sur le téléphone. Le DNS de cette box bloque aussi l'adresse de production.
- **Proposition** : distinguer « pas d'Internet » de « serveur injoignable », et proposer d'essayer un autre réseau. À part : un nom de domaine propre pour l'API.
- **Critère d'acceptation** : avec Internet actif et serveur introuvable, le message apparaît en moins de 15 secondes, ne demande pas de se connecter à Internet et propose une action.

## UX-03 : « Retour » ferme l'app pendant l'inscription

- **Écran** : « Configurez votre boutique » (étape 2 sur 3).
- **Image** : ![Étape 2](images/ux-03-boutique.png)
- **Problème** : juste après la création du compte, le bouton « Retour » du téléphone ferme l'app sans prévenir.
- **Impact** : le commerçant peut croire son inscription perdue. À la réouverture, l'app reprend bien à l'étape 2, mais UX-01 apparaît ensuite.
- **Proposition** : demander une confirmation, en disant que le compte est déjà créé.
- **Critère d'acceptation** : à l'étape 2, « Retour » ne ferme jamais l'app sans confirmation.

## UX-04 : logo vide sur l'écran de connexion

- **Écran** : « Connexion ».
- **Image** : ![Connexion](images/ux-04-logo.png)
- **Problème** : un carré brun uni remplace le logo (`AuthBrandBand`).
- **Impact** : le premier écran paraît inachevé.
- **Proposition** : y mettre l'icône de l'app.
- **Critère d'acceptation** : la même icône que sur le Play Store est visible à côté de « Ma Caisse », en clair et en sombre.

## UX-05 : stock de départ mal nommé

- **Écran** : fiche produit, « Derniers mouvements ».
- **Image** : ![Mouvements](images/ux-05-stock-initial.png)
- **Problème** : le produit vient d'être créé avec 24 unités, jamais modifié. Son premier mouvement s'affiche « Modification du produit, + 24 ».
- **Impact** : le commerçant peut croire que quelqu'un a changé son stock, surtout s'il a des employés.
- **Proposition** : afficher « Stock de départ ».
- **Critère d'acceptation** : le premier mouvement d'un produit créé avec un stock s'affiche « Stock de départ » ; une vraie modification garde son libellé actuel.

## UX-06 : catégories cachées dans un menu

- **Écran** : onglet Stock, menu ⋮ → « Catégories ».
- **Image** : ![Menu](images/ux-06-menu-categories.png)
- **Problème observé** : depuis l'onglet Stock, la gestion des catégories passe par le menu ⋮. On peut aussi en créer une depuis la fiche d'un nouveau produit (« + Nouvelle catégorie… »).
- **Hypothèse** : un commerçant peu habitué au téléphone ne pensera pas à ouvrir ce menu.
- **Proposition** : ajouter « Gérer les catégories » dans le filtre « Catégorie » de la liste.
- **Critère d'acceptation** : sur 5 commerçants, au moins 4 trouvent où renommer une catégorie en moins de 30 secondes, sans aide.

## UX-07 : « Retour » ferme l'app après une vente

- **Écran** : feuille « Vente enregistrée ».
- **Image** : ![Vente enregistrée](images/ux-07-vente-enregistree.png)
- **Problème** : un seul appui sur le bouton « Retour » du téléphone a fermé l'app au lieu de fermer la feuille. À la réouverture, le PIN est redemandé. Observé une fois (vente n° 2) ; à reproduire, cause non établie.
- **Impact** : geste très courant sur Android, juste après chaque vente. Le vendeur peut croire la vente perdue et doit ressaisir son PIN devant le client. La vente, elle, était bien enregistrée.
- **Proposition** : « Retour » ferme la feuille et revient à l'onglet Vendre. À traiter avec UX-03.
- **Critère d'acceptation** : après 10 ventes suivies de « Retour », l'app reste ouverte 10 fois sur 10, sur l'onglet Vendre.

## UX-08 : « En attente de synchro » alors que tout va bien

- **Écran** : feuille « Vente enregistrée », premières secondes.
- **Image** : ![Attente](images/ux-08-attente-synchro.png)
- **Problème** : téléphone en ligne, la feuille affiche d'abord en orange « En attente de synchro · n° de reçu au retour du ré… » (phrase coupée), bouton « Reçu PDF » grisé, puis « Reçu n° 1 ».
- **Impact** : mot technique et couleur d'alerte sur une vente réussie.
- **Proposition** : en ligne, afficher « Numéro du reçu en cours… » ; garder le message orange pour le vrai hors connexion, en phrase courte : « Reçu numéroté dès le retour d'Internet ».
- **Critère d'acceptation** : en ligne, aucun message orange dans les 5 premières secondes ; hors connexion, la phrase est lisible en entier sur un écran de 360 dp.

## UX-09 : recherche oubliée dans l'historique

- **Écran** : onglet Historique.
- **Image** : ![Recherche](images/ux-09-recherche.png)
- **Problème** : recherche « huile », ouverture d'une vente, puis passage par d'autres onglets. Quelques minutes et une vente plus tard, l'historique filtre toujours sur « huile » : « 1 vente », alors qu'il y en a 3.
- **Impact** : le commerçant peut croire qu'une vente a disparu, surtout juste après une vente hors connexion.
- **Proposition** : vider la recherche quand on quitte l'onglet, ou afficher « 1 vente sur 3 · Tout afficher ».
- **Critère d'acceptation** : après une recherche, une nouvelle vente et un retour dans l'Historique, cette vente est visible sans aucun geste.

## UX-10 : Bluetooth « refusé » sans avoir été demandé

- **Écran** : Paramètres → Imprimante, première visite.
- **Image** : ![Bluetooth](images/ux-10-bluetooth.png)
- **Problème** : le titre est « Accès Bluetooth refusé », alors que l'app n'a encore rien demandé. Le code affiche ce message dès que l'autorisation n'est pas accordée (`bluetooth_setup_page.dart`).
- **Impact** : le commerçant croit avoir fait une erreur ou que son téléphone ne convient pas.
- **Proposition** : à la première visite, « Connectez votre imprimante » ; garder « refusé » pour un vrai refus.
- **Critère d'acceptation** : le mot « refusé » n'apparaît qu'après un refus réel du commerçant.

## UX-11 : retour client difficile à trouver

- **Écran** : Historique → une vente.
- **Image** : ![Retour](images/ux-11-retour.png)
- **Problème observé** : « Retourner des articles » se trouve sous le reçu et sous « Infos internes · non visibles du client ». Il faut faire défiler la page, et rien ne l'annonce.
- **Hypothèse** : un commerçant Starter ne trouvera pas seul cette fonction qu'il paie.
- **Proposition** : placer le bouton sous le total du reçu.
- **Critère d'acceptation** : le bouton est visible sans défiler pour une vente de 3 articles ; au moins 4 commerçants sur 5 le trouvent en moins de 30 secondes.
