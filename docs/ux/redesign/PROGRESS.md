# Avancement

| Phase | Statut | Branche | Validation |
|---|---|---|---|
| P0 Audit et préparation | Terminée, **en attente de validation** | `docs/refonte-p0`, locale, non poussée | |
| P1 à P13 | À faire | | |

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
