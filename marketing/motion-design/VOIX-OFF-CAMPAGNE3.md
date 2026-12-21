# Campagne 3 — Script de la voix off

Film : « Le réseau s'arrête. Pas votre commerce. »

Ce fichier est lu par `npm run c3:voix` : modifier une phrase ici, relancer la commande, et la voix, les sous-titres et le calage suivent. Garder la forme des tableaux (N°, phrase, durée visée). Les instants de chaque phrase sont dans `voix/campagne3/voix.json`.

Voix actuelle : « Awa », voix de synthèse créée sur ce Mac avec Qwen3-TTS (Apache 2.0, coût 0). Elle n'imite aucune personne réelle. L'accent ivoirien a été demandé au modèle, sans garantie : l'oreille décide.

## Les phrases

| N° | Phrase | Durée | Intention |
|---|---|---|---|
| 1 | Les clients arrivent, les ventes s'enchaînent… | 2,5 s | Vivant, joyeux |
| 2 | Mais soudain, plus de connexion Internet ! | 2,5 s | Surprise, sans drame |
| 3 | Avec Ma Caisse, votre commerce continue. | 3 s | Calme, rassurant : la phrase clé |
| 4 | Enregistrez vos ventes, suivez votre stock et remettez vos reçus, même hors ligne. | 5,5 s | Dynamique ; appuyer « même hors ligne » |
| 5 | Dès que la connexion revient, vos données se synchronisent. | 3,5 s | Soulagé |
| 6 | Transformez votre téléphone en caisse enregistreuse, et commencez gratuitement. | 4,5 s | Invitation souriante |
| 7 | Ma Caisse. Le réseau s'arrête. Pas votre commerce. | 4 s | Lent, trois temps bien séparés |

Phrases courtes, pour les versions de 30 et 15 secondes :

| N° | Phrase | Durée | Version |
|---|---|---|---|
| 8 | Au retour du réseau, vos données se synchronisent. | 2,5 s | 30 s |
| 9 | Commencez gratuitement. | 1,5 s | 30 s |
| 10 | Plus de connexion Internet ? | 1,5 s | 15 s |
| 11 | Vendez, même hors ligne. | 2 s | 15 s |

Ordre : **35 s** 1 à 7 · **30 s** 1, 2, 3, 4, 8, 9, 7 · **15 s** 10, 3, 11, 7.

## Si vous préférez une vraie voix

Enregistrer au téléphone, dans une pièce calme et meublée, chaque phrase 3 fois. Ranger les prises dans `voix/campagne3/prises/` (`1a.m4a`, `1b.m4a`, `2a.m4a`…), puis `npm run c3:voix -- --moteur fichiers`. Obtenir d'abord l'accord écrit de la personne : usage publicitaire, supports, pays, durée, rémunération, et pas de clonage de sa voix sans nouvel accord.
