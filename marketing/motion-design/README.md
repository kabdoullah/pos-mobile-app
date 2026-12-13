# Ma Caisse — vidéo publicitaire (Remotion)

Film publicitaire de 40 s pour l'application Ma Caisse, en motion design : React + TypeScript strict, rendu par [Remotion](https://www.remotion.dev) 4.
Ce dossier est indépendant de l'application Flutter : il n'en importe rien et ne la modifie pas.

| Livrable | Fichier (après rendu) |
|---|---|
| Vertical 9:16, 1080×1920, 30 i/s, H.264 (Reels, TikTok, Shorts, statut WhatsApp) | `out/ma-caisse-publicite-verticale.mp4` |
| Horizontal 16:9, 1920×1080 (YouTube, Facebook, LinkedIn) | `out/ma-caisse-publicite-horizontale.mp4` |
| Miniatures | `out/miniature-verticale.png` (1080×1920), `out/miniature-horizontale.png` (1280×720) |
| Script de voix off minuté | [`VOIX-OFF.md`](VOIX-OFF.md) |

## Commandes

```bash
npm install                 # une fois (Node 20+)
npm run studio              # prévisualisation interactive (http://localhost:3000)
npm run typecheck           # TypeScript strict
npm run render:vertical     # MP4 vertical
npm run render:horizontal   # MP4 horizontal
npm run render:thumbnails   # deux miniatures PNG
npm run render:all          # tout, puis normalisation du son à −14 LUFS (ffmpeg requis)
npm run music               # régénère la musique (après un changement de timeline)
npm run sfx                 # régénère les effets sonores
node scripts/preview-stills.mjs MaCaisseVertical 90 300 690 --safe   # images de contrôle, avec zones de sécurité
```

Dans le studio, la propriété `showSafeZone` affiche en rouge les zones masquées par l'interface des réseaux sociaux. Les textes importants restent dans le cadre pointillé (x 90–940, y 250–1480).

## Structure

```
src/
├── config/
│   ├── content.ts      textes, produits et chiffres de démonstration  ← modifier les textes ici
│   ├── theme.ts        couleurs, polices, ressorts d'animation        ← modifier les couleurs ici
│   ├── timeline.json   durée des scènes et instants des actions        ← modifier les durées ici
│   └── timeline.ts     accès typé à la timeline
├── components/         briques réutilisables
│   ├── Phone.tsx       téléphone générique + caméra (PhoneStage)
│   ├── primitives.tsx  titre animé (Headline), fond, icônes, doigt (Tap)
│   └── Showcase.tsx    logo animé, badges, imprimante, bulle de message, cahier, pastille réseau
├── screens/AppScreens.tsx  écrans de l'app reproduits en React
├── scenes/Scenes.tsx   les 8 scènes, verticales et horizontales
├── Main.tsx            enchaînement, transitions, bande son
└── Root.tsx            compositions et miniatures
scripts/                synthèse de la musique et des effets, images de contrôle, mastering du son
public/                 polices, badges, icône, audio
```

## Modifier

**Les textes** — `src/config/content.ts`, objet `copy`. Un mot entre astérisques (`*stock*`) est mis en couleur. Mettre une espace insécable (` `) avant `?`, `!` et `:`. Les produits, prix et chiffres de la démonstration sont dans le même fichier (`products`, `heroSale`, `cashDay`) ; les totaux se recalculent.

**Les couleurs** — `src/config/theme.ts`. `brand` = couleurs de la campagne (cacao, or, crème) ; `app` = couleurs de l'application, à garder identiques à `lib/app/theme/` pour que les écrans restent fidèles.

**Les écrans (captures)** — `src/screens/AppScreens.tsx`. Ce ne sont pas des captures d'écran mais des écrans redessinés en React : texte net à toutes les échelles et éléments animables. Les libellés reprennent ceux de l'application 1.7.0 ; si l'app change, corriger le composant concerné (`SellScreen`, `ScannerScreen`, `CheckoutScreen`, `SaleDoneSheet`, `StockScreen`, `CashScreen`, `CloseCashScreen`). Les constantes `SELL`, `CHECKOUT`, `SHEET`, `CASH` donnent la position des boutons (en dp, écran de 412×892) : les doigts animés s'y posent.

**La durée** — `src/config/timeline.json`. `scenes` donne le début et la durée de chaque scène en images (30 i/s) ; `actions` donne les instants des gestes, relatifs au début de la scène. Les durées sont des multiples de 16 images (un temps de la musique à 112,5 BPM) : garder ce rythme, puis lancer `npm run music` pour que la musique suive. `durationInFrames` doit valoir la fin de la dernière scène.

**Une voix off** — voir [`VOIX-OFF.md`](VOIX-OFF.md).

## Musique et effets sonores

**Musique : composition originale, générée par `scripts/generate-music.mjs`** (synthèse en Node, sans échantillon externe). C'est un groove afro-house chaleureux en fa majeur, à 112,5 BPM, calé sur la timeline : tension sur le cahier, impact à la révélation, filtre « coupure » pendant la scène hors ligne, accord final sur le logo. Elle appartient au projet : aucune licence tierce, aucune attribution, aucun risque de réclamation Content ID.

Le brief demandait une piste Pixabay Music sous licence commerciale. Le site a refusé le téléchargement automatisé (HTTP 403), donc aucune piste ni licence n'a pu être vérifiée : la piste synthétique sert de version temporaire, comme convenu. Pour la remplacer :
1. choisir une piste sur [pixabay.com/music](https://pixabay.com/music/) (instrumentale, 110 à 120 BPM) ;
2. lire la [licence de contenu Pixabay](https://pixabay.com/service/license-summary/) : usage commercial permis sans attribution, mais pas de revente de la piste seule ni d'enregistrement dans un système d'identification de contenu (Content ID) ; garder une copie de la page de la piste et de la licence à la date du téléchargement ;
3. poser le fichier dans `public/audio/music/` et changer le chemin dans `Soundtrack` (`src/Main.tsx`) ;
4. noter ici le titre, l'auteur, l'URL et la date.

**Effets sonores : originaux**, générés par `scripts/generate-sfx.mjs` (tap, bip de scan, validation, souffle, crayon, imprimante, tiroir, notification, coupure et retour du réseau…). Aucune licence tierce.

## Ressources tierces

| Ressource | Source | Licence / règles |
|---|---|---|
| Inter (Regular, Medium, SemiBold) | copiée de l'application (`assets/fonts`) | SIL Open Font License 1.1 — `public/fonts/Inter-OFL.txt` |
| Caveat (écriture du cahier) | [github.com/google/fonts](https://github.com/google/fonts/tree/main/ofl/caveat) | SIL Open Font License 1.1 — `public/fonts/Caveat-OFL.txt` |
| Badge « Disponible sur Google Play » | badge officiel Google, en français ([play.google.com/intl/fr/badges](https://play.google.com/intl/fr/badges/)) | ne pas le modifier ni le recolorer, taille au moins égale aux autres badges ; ajouter « Google Play et le logo Google Play sont des marques de Google LLC. » dans la description de la publication |
| Badge « Télécharger dans l'App Store » | [Apple Marketing Tools](https://toolbox.marketingtools.apple.com/), noir, en français | [règles d'Apple](https://developer.apple.com/app-store/marketing/guidelines/) : badge officiel non modifié et non déformé |
| Icône Ma Caisse | icône de l'application | propriété du projet |

Le téléphone est un appareil générique dessiné en CSS : il n'imite aucun modèle réel. Le logo de WhatsApp n'est pas reproduit, seul le nom est cité.

## Règles de contenu

La vidéo ne montre que ce que l'application en production (1.7.0) fait réellement, avec des données de démonstration (« Boutique Chez Awa ») :
- pas de témoignage, de statistique ni de promesse chiffrée ;
- le mobile money est un mode de paiement **enregistré**, l'app ne l'encaisse pas ;
- « Stock bas » est un indicateur à l'écran, pas une notification ;
- pas de PDF dans la scène hors ligne (il demande le réseau) ;
- le billetage et les entrées/sorties de caisse (formules payantes) ne sont pas mis en avant ; « Gratuit » désigne la formule Découverte.
