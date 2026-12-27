# Backlog UX : à traiter pendant la refonte

Ces sujets ne sont **pas** corrigés pendant la stabilisation (`BUGFIX-PLAN.md`). Ils changent l'organisation de l'app, pas son bon fonctionnement. Constats détaillés et images : `UX-AUDIT-TUTORIEL.md`.

| Sujet | Constat ou besoin | Critère d'acceptation connu |
|---|---|---|
| UX-06 : catégories cachées dans le menu ⋮ du Stock | Emplacement observé, gêne supposée | 4 commerçants sur 5 trouvent où renommer une catégorie en moins de 30 s |
| UX-11 : « Retourner des articles » en bas du détail d'une vente | Emplacement observé, gêne supposée | Bouton visible sans défiler pour une vente de 3 articles ; 4 commerçants sur 5 le trouvent en moins de 30 s |
| Refonte du design system | Demandé | À définir |
| Refonte de la navigation | Demandé | À définir |
| Réorganisation des écrans | Demandé | À définir |
| Mises en page propres aux tablettes | UX-12 se limite à occuper l'écran ; Vendre a déjà trois colonnes, les autres listes restent étirées sur une seule | À définir |
| Onboarding interactif | Demandé | À définir |

## Reporté depuis la stabilisation

- **Heure des mouvements de stock** : affichée en heure universelle, pas à l'heure du téléphone (`stock_movement_mappers.dart`, conversion locale absente). Sans effet en Côte d'Ivoire (UTC+0). À corriger dans la prochaine version.
- **Brouillon du formulaire boutique** (UX-03) : l'étape d'inscription est conservée, pas le texte tapé mais non validé.
- **Nom de domaine propre pour l'API** (UX-02) : certains réseaux bloquent `duckdns.org`. Un meilleur message aide le commerçant, mais ne débloque pas la synchro. C'est un sujet d'infrastructure, pas d'UX, à traiter à part.
