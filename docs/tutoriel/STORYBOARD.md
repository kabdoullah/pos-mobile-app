# Tutoriel vidéo Ma Caisse : storyboard

État : **validé le 26 décembre 2026**. Captures des chapitres 2 à 17 faites le même jour. Textes : `NARRATION.md`, plus courts que les durées prévues ici. Établi le 26 décembre 2026 d'après le code de la version 1.8.1 (17), celle du Play Store.
Les libellés entre « » sont ceux de l'app ; ils seront revérifiés à l'écran pendant les captures.

## 1. Ce que Starter contient vraiment

Prix : **2 000 FCFA par mois**. Source : `pos-mobile/app/modules/subscriptions/plans.py`.

| Fonction | Découverte (gratuit) | Starter |
|---|---|---|
| Ventes, produits, catégories, stock | Oui | Oui |
| Ouvrir et clôturer la caisse (montant total) | Oui | Oui |
| Reçu : impression, WhatsApp, PDF | Oui | Oui |
| Vente sans connexion | Oui | Oui |
| Bénéfice estimé du jour | Oui | Oui |
| Historique des ventes | 30 derniers jours | **Illimité** |
| Retours clients | Non | **Oui** |
| Entrées et sorties d'argent, historique des caisses | Non | **Oui** |
| Comptage par billets et pièces | Non | **Oui** |

À ne pas montrer ni promettre :

- « Dépenses » et « Rapports de ventes » : prévus dans les droits Starter, mais ils n'existent pas dans l'app.
- Employés, rôles, activité par employé : formule Business.

## 2. Adaptations du plan demandé

| Demandé | Réalité | Choix |
|---|---|---|
| Statistiques | Pas d'écran de statistiques. L'Accueil montre la journée ; l'Historique donne le nombre de ventes et le total d'une période | Chapitre « Vos chiffres du jour » |
| Bénéfices | « Bénéfice estimé » du jour (et d'hier) seulement, si le prix d'achat est rempli | Dire « estimé », et que loyer et transport ne sont pas retirés |
| Hors connexion en chapitre 15 | Une vente demande une caisse ouverte | Placé avant la clôture |
| Hors connexion | Indisponibles sans réseau : ajustement du stock, reçu PDF, numéro de reçu, retour sur une vente pas encore envoyée | Le dire clairement |
| Impression | Il faut une imprimante Bluetooth réelle | Filmée si elle existe ; sinon écran de réglage, WhatsApp et PDF, sans impression simulée |
| (absent) | Entrées et sorties d'argent : avantage Starter | Chapitre 13 ajouté |
| Abonnement | Paiement Wave vérifié à la main, activation non immédiate | Page des formules seulement ; ni paiement ni numéro Wave à l'écran |

## 3. La boutique d'exemple

**Boutique Aya**, Yopougon. Catégories : Boissons, Alimentation, Entretien.
Noms sans accents, pour une saisie automatique fiable. Aucune marque.

| Produit | Catégorie | Achat | Vente | Marge | Stock | Alerte |
|---|---|---|---|---|---|---|
| Eau 1,5 L | Boissons | 325 | 400 | 75 | 24 | 6 |
| Soda 33 cl | Boissons | 350 | 500 | 150 | 24 | 6 |
| Riz 1 kg | Alimentation | 550 | 650 | 100 | 20 | 5 |
| Huile 1 L | Alimentation | 1 100 | 1 300 | 200 | 12 | 3 |
| Sucre 1 kg | Alimentation | 700 | 800 | 100 | 10 | 3 |
| Savon | Entretien | 250 | 350 | 100 | 15 | 4 |

### La journée, calculée d'avance

| Étape | Opération | Tiroir |
|---|---|---|
| Ouverture | 1 × 5 000, 3 × 1 000, 2 × 500, 5 × 200 | 10 000 |
| Vente 1, espèces | 2 riz + 1 huile + 3 eaux = 3 800 ; reçu 5 000, rendu 1 200 | 13 800 |
| Vente 2, Wave | 2 savons + 1 sucre = 1 500 | 13 800 |
| Retour | 1 eau revendable, 400 rendus en espèces | 13 400 |
| Sortie | Fournitures (sachets), 1 500 | 11 900 |
| Vente 3, hors connexion | 2 sodas = 1 000 | 12 900 |
| Clôture | 1 × 10 000, 1 × 2 000, 1 × 500, 2 × 200 | 12 900 |

Chapitre 14 (avant la vente 3) : chiffre d'affaires 4 900, 2 ventes, panier moyen 2 650, bénéfice estimé 850, marge 17 %.
Ces valeurs suivent les règles de calcul du code ; si l'écran diffère, c'est l'écran qui fait foi et l'écart est signalé.

## 4. Habillage

- **16:9** : téléphone d'un côté, étapes numérotées de l'autre. La capture (1080 × 2400) est assez fine pour zoomer sans flou.
- **Appui** : cercle dessiné au montage à l'endroit exact du toucher, un peu avant l'action.
- **Un écran, une idée** : l'image se fige pendant une explication longue.
- **Fin de chapitre** : une phrase « À retenir ».
- **Voix** : celle d'Awa (campagne 3), phrases de 15 mots au plus. Elle parle à 149 mots par minute ; viser environ 125 grâce à des pauses.
- **Mots** : « envoyer » plutôt que « synchroniser », « ce qui devrait être dans le tiroir » pour « Solde théorique ». Le mot affiché est montré, puis expliqué.

## 5. Chapitres (environ 19 minutes)

### 1. Présentation (0:45)
- **Sert à** : comprendre ce que l'app remplace, le cahier et la calculatrice.
- **Images** : logo (4 s), puis aperçus réels : vente, reçu, chiffres du jour.
- **Voix** : « Bonjour et bienvenue. Aujourd'hui, on apprend à utiliser Ma Caisse, pas à pas, avec la boutique d'Aya. »
- **Résultat** : le commerçant sait ce qu'il saura faire à la fin.

### 2. Créer sa boutique (1:30)
- **Où** : premier écran, « Créer un compte ».
- **Étapes** : téléphone, e-mail, mot de passe → nom et adresse de la boutique → code PIN à 6 chiffres, deux fois → « Votre boutique est prête ».
- **Expliquer** : le mot de passe sert à se connecter, le PIN à ouvrir la caisse. Informations fiscales : facultatives.
- **Masqué** : téléphone, e-mail, mot de passe, pavé du PIN.
- **Résultat** : l'Accueil, avec « Premiers pas ».

### 3. L'écran d'accueil (1:00)
- **Étapes** : les cinq onglets (Accueil, Vendre, Stock, Historique, Paramètres), « Premiers pas », l'état de la caisse, l'indicateur de connexion.
- **Résultat** : savoir où toucher pour vendre, voir son stock, retrouver une vente.

### 4. Les catégories (0:50)
- **Sert à** : ranger les produits comme sur les étagères.
- **Où** : Stock → ⋮ en haut à droite → « Catégories ».
- **Étapes** : « Ajouter une catégorie », Boissons, « Créer » ; puis Alimentation et Entretien, en accéléré.
- **Résultat** : trois catégories. Préciser que c'est facultatif.

### 5. Les produits et les prix (1:45)
- **Où** : Stock → « Ajouter un produit », puis « Nouveau produit ».
- **Étapes** : Eau 1,5 L en entier (nom, prix d'achat, prix de vente, stock, seuil d'alerte, catégorie) ; les autres en accéléré.
- **Expliquer** : le prix d'achat est facultatif, mais sans lui pas de bénéfice estimé. Montrer « Marge estimée ».
- **Citer** : scan du code-barres et import Excel.
- **Résultat** : six produits.

### 6. Le stock (1:15)
- **Sert à** : savoir ce qui reste ; chaque vente retire toute seule.
- **Étapes** : Eau 1,5 L → « Ajuster le stock » → Entrée, 12, « Réception fournisseur » → 24 devient 36. Citer Sortie (casse, périmé, vol) et les vues « Stock bas » et « Ruptures ».
- **Préciser** : demande Internet.
- **Résultat** : 36 en stock, mouvement visible.

### 7. Ouvrir la caisse (1:00)
- **Sert à** : noter l'argent déjà dans le tiroir le matin.
- **Où** : Accueil → « Ouvrir la caisse ».
- **Étapes** : « Billets et pièces » (Starter), saisir les coupures, 10 000. Citer « Total seulement ».
- **Résultat** : « Caisse ouverte », 10 000 F.

### 8. La première vente (1:00)
- **Où** : onglet Vendre.
- **Étapes** : toucher Riz deux fois, Huile une fois, Eau trois fois ; corriger une quantité ; montrer la recherche et l'affichage en grille.
- **Résultat** : « Encaisser · 3 800 F ».

### 9. Encaisser et rendre la monnaie (1:15)
- **Étapes** : « Encaisser » → Espèces → montant reçu 5 000 → « À rendre au client » 1 200 → « Valider la vente ». Puis la vente 2, en Wave.
- **Insister** : Ma Caisse n'encaisse pas le mobile money. Vérifier d'abord la réception de l'argent sur son téléphone.
- **Résultat** : « Vente enregistrée », la monnaie en grand.

### 10. Le reçu (1:00)
- **Étapes** : « Envoyer par WhatsApp » → numéro du client → « Ouvrir WhatsApp » ; « Reçu PDF » ; réglage de l'imprimante Bluetooth.
- **Masqué** : contacts et conversations. Coupure dès l'ouverture de WhatsApp.
- **Résultat** : le client a son reçu. Un reçu se renvoie plus tard depuis l'Historique.

### 11. Retrouver une vente (0:50)
- **Où** : onglet Historique.
- **Étapes** : Aujourd'hui, Hier, 7 jours, Ce mois-ci, Dates ; recherche par produit, montant ou numéro de reçu ; ouvrir la vente 1.
- **Starter** : l'historique n'est plus limité à 30 jours.

### 12. Un client rapporte un article (1:15, Starter)
- **Où** : Historique → la vente → « Retourner des articles ».
- **Étapes** : 1 eau → « Revendable » → « Changement d'avis » → Espèces → vérifier → cocher « J'ai remis 400 F au client » → « Enregistrer le retour ».
- **Expliquer** : revendable, l'article revient en stock ; endommagé, non.
- **Résultat** : « Retour enregistré », stock + 1, tiroir − 400.

### 13. Argent qui entre ou sort du tiroir (0:50, Starter)
- **Sert à** : noter un achat de sachets ou un ajout de monnaie, pour que le compte soit juste le soir.
- **Où** : Accueil → « Entrée / sortie » → « Sortie ».
- **Étapes** : 1 500 → « Fournitures » → « Retirer 1 500 F ».
- **Résultat** : le mouvement apparaît, le solde baisse.

### 14. Vos chiffres du jour (1:00)
- **Où** : Accueil.
- **Étapes** : chiffre d'affaires, nombre de ventes, panier moyen, bénéfice estimé, espèces et mobile money ; alertes de stock.
- **Voix** : « Le bénéfice estimé, c'est le prix de vente moins le prix d'achat. Le loyer, le transport et vos autres dépenses ne sont pas retirés. »

### 15. Vendre sans connexion (1:15)
- **Étapes** : couper le réseau → vente 3 → « En attente de synchro » → rétablir → la vente reçoit son numéro. Vérifier dans Paramètres → « Synchronisation ».
- **Préciser** : reconnecter le téléphone au moins une fois par semaine, et ne pas se déconnecter du compte tant qu'une vente attend.
- **Résultat** : rien n'est perdu.

### 16. Clôturer la caisse (1:20)
- **Sert à** : comparer l'argent compté et l'argent attendu.
- **Étapes** : « Clôturer » → compter. D'abord un oubli volontaire (12 400) : l'app affiche un déficit de 500 → « Modifier » → ajouter la pièce de 500 → 12 900, « Caisse équilibrée » → « Clôturer la caisse ».
- **Expliquer** : un écart demande un commentaire ; le mobile money n'est pas dans le tiroir.
- **Résultat** : « Caisse clôturée ».

### 17. Votre abonnement Starter (1:15)
- **Où** : Paramètres → « Mon abonnement ».
- **Étapes** : formule, date de fin, puis les quatre avantages, chacun avec un rappel d'image.
- **Dire** : 2 000 FCFA par mois. À la fin, retour à la formule gratuite, sans perdre ses données.
- **Fin** : boutons des stores, « À vous de jouer ».

## 6. Versions verticales

Six vidéos de moins de 60 s, recadrées pour le téléphone : ajouter un produit, première vente et monnaie, envoyer un reçu, faire un retour, vendre sans connexion, clôturer la caisse.

## 7. Audit UX : pistes à vérifier pendant les captures

Hypothèses tirées du code, **pas encore observées**. Le rapport `docs/ux/UX-AUDIT-TUTORIEL.md` sera rempli pendant les captures, avec image, gravité et critère d'acceptation.

1. Les catégories sont cachées dans le menu ⋮ de l'onglet Stock.
2. Un retour se fait seulement depuis le détail d'une vente ; rien ne l'annonce ailleurs.
3. « Retour client » existe aussi comme motif d'ajustement du stock : risque de compter l'article deux fois, sans remboursement.
4. « Entrée » et « Sortie » désignent tantôt la marchandise, tantôt l'argent.
5. Termes difficiles : « Solde théorique », « En attente de synchro », « Mobile money hors tiroir », « NCC ».
6. Aucun bénéfice par semaine ou par mois.
7. Un produit créé sans stock de départ n'est pas suivi ; il faut passer par « Modifier » et non par « Ajuster ».
8. Un message de l'écran imprimante tutoie (« Ouvre les paramètres »), le reste de l'app vouvoie.
9. Mot de passe puis PIN à 6 chiffres dès l'inscription : confusion possible.
