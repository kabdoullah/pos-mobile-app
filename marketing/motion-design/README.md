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

---

# Campagne 2 « Le compte » (décembre 2026)

Nouvelle publicité, indépendante de la première : les montants FCFA d'une journée sont le fil rouge. L'accroche fait défiler des compteurs financiers. Ensuite, les ventes notées sur des bouts de papier s'aimantent dans l'Historique de l'app. Les vidéos de la première campagne (`out/*.mp4`) ne sont pas touchées : tout ce qui suit est rendu dans `out/campagne-2/`.

## Commandes

```bash
npm run c2:audio        # musique (35 s et 15 s) et effets sonores originaux → public/audio/campagne2/
npm run c2:render       # les 5 vidéos et les 2 miniatures, puis le mastering −14 LUFS de ces seuls fichiers
npx remotion studio     # compositions Campagne2Vertical, Campagne2Carre, Campagne2Horizontal,
                        # Campagne2Court15Vertical, Campagne2Court15Carre, Campagne2Miniature*
```

Contrôle des zones sûres : passer `showSafeZone: true` dans les props de la composition (studio).
Images fixes : `npx remotion still src/index.ts Campagne2Vertical sortie.png --frame=N`. Le script `scripts/preview-stills.mjs` reste bloqué au chargement du composant racine : utiliser la CLI.

## Livrables (`out/campagne-2/`)

| Fichier | Format | Durée |
|---|---|---|
| `ma-caisse-campagne2-vertical-35s.mp4` | 1080 × 1920 (Reels, TikTok, Shorts) | 35 s |
| `ma-caisse-campagne2-carre-35s.mp4` | 1080 × 1080 (fils Instagram, Facebook) | 35 s |
| `ma-caisse-campagne2-horizontal-35s.mp4` | 1920 × 1080 (YouTube, Facebook) | 35 s |
| `ma-caisse-campagne2-vertical-15s.mp4` | 1080 × 1920 | 15 s |
| `ma-caisse-campagne2-carre-15s.mp4` | 1080 × 1080 | 15 s |
| `ma-caisse-campagne2-miniature-verticale.png` / `-horizontale.png` | 1080 × 1920 / 1280 × 720 | — |

Les vidéos sont en H.264 (CRF 18), yuv420p, 30 i/s, avec un son AAC 48 kHz normalisé à −14 LUFS.

## Code

`src/campagne2/` :
- `data.ts` : la journée de démonstration ;
- `theme.ts` : les couleurs de l'app 1.8.1 et de la campagne ;
- `layout.ts` : les positions par format ;
- `screens.tsx` : les écrans de l'app redessinés ;
- `scenes.tsx` : les 7 scènes ;
- `Film.tsx` : le film, la version 15 s et les effets sonores ;
- `receipt.tsx`, `Thumbnail.tsx`, `kit.tsx`, `phone.tsx`.

Scripts : `scripts/campagne2-music.mjs`, `scripts/campagne2-sfx.mjs`.

## Fidélité à l'application et chiffres

- **Écrans :** redessinés d'après Ma Caisse 1.8.1, lancée sur le simulateur iOS avec un serveur local et un compte de démonstration. Les libellés, mises en page et couleurs ont été relevés sur ces captures et dans `lib/app/theme/`.
- **Scène hors ligne :** reconstruite à partir du code (`OfflineStatusIndicator`, feuille de confirmation), car le simulateur ne coupe pas le réseau.
- **Chiffres :** les ventes de `data.ts` ont été saisies dans l'app réelle. Elle affiche les mêmes résultats :
  - après 6 ventes : 23 700 FCFA de chiffre d'affaires, 4 900 FCFA de bénéfice estimé, 21 % de marge ;
  - après la vente n° 7 : 26 200 / 5 450 FCFA, stock valorisé à 128 100 FCFA, sucre en « Stock bas » à 4.
- **Bénéfice estimé :** même calcul que l'app (`MarginSummary`) : ventes moins prix d'achat des articles vendus. Il n'est jamais présenté comme un bénéfice net, et une mention le rappelle à l'écran.
- **Écart volontaire :** les ventes payées par mobile money affichent « Mobile money » et non le nom de l'opérateur, pour ne citer aucune marque tierce.
- **Fonctions montrées :** uniquement celles de la formule gratuite Découverte ou visibles sans abonnement (vente, stock, résumé du jour, caisse, reçu imprimé ou WhatsApp, hors ligne). La mention « Formule Découverte gratuite · formules payantes disponibles » évite de laisser croire que tout est gratuit.
- **Pas de statistiques ni de témoignages.** Les exemples de la scène des problèmes (« 45 000 F ≠ 47 500 F », « 23:47 ») sont des illustrations.

## Musique et effets sonores (campagne 2)

- **Musique :** composition originale générée par `scripts/campagne2-music.mjs`. C'est de la synthèse en Node, sans aucun échantillon ni boucle externe : piano électrique FM, guitare pincée de type highlife (Karplus-Strong), log drum, congas, shakers. Le tempo est de 120 BPM, soit 1 temps = 15 images.
  - Tension en fa mineur pendant l'accroche et les problèmes.
  - Montée pendant l'aimant, puis résolution en la bémol majeur sur « Découvrez Ma Caisse ».
  - Le son s'étouffe hors ligne et s'ouvre au retour du réseau.
  - Accord final sur la composition finale.
  - La version 15 s (`--cut15`) suit le même plan, resserré.
- **Effets sonores :** originaux, générés par `scripts/campagne2-sfx.mjs` (compteurs, papier, aimant, arrivées, tap, vente, imprimante, réseau, synchro, logo).
- **Licence :** l'ensemble appartient au projet. Aucune licence tierce, aucune attribution, aucun risque de réclamation Content ID.

## Ressources tierces ajoutées

| Ressource | Source | Licence |
|---|---|---|
| Inter variable (titres de la campagne 2) | [github.com/google/fonts](https://github.com/google/fonts/tree/main/ofl/inter) | SIL Open Font License 1.1 — `public/fonts/InterVariable-OFL.txt` |

Les badges des stores et les autres polices sont ceux de la première campagne (tableau « Ressources tierces » ci-dessus). Les mêmes règles s'appliquent : badges officiels non modifiés, et la mention des marques Google dans la description de la publication.

---

# Campagne 3 « Le commerce continue » (décembre 2026)

Concept : « Le réseau s'arrête. Pas votre commerce. » Une boutique en papier découpé tourne au rythme de la musique. À la coupure, tout se fige et passe à l'indigo. Un doigt sur Ma Caisse lance une onde qui relance le commerce, alors que le réseau est toujours coupé. Les vidéos des campagnes 1 et 2 ne sont pas touchées.

## Commandes

```bash
npm run c3:audio        # musique (35, 30, 15 s) et effets sonores → public/audio/campagne3/
npm run c3:voix         # voix off, sous-titres et calage (voir « Voix off automatique »)
npm run c3:render       # 5 vidéos sans voix, 5 avec voix et 2 miniatures dans out/campagne-3/, son réglé à −14 LUFS
npm run c3:render -- Campagne3VerticalVoix   # une seule vidéo ; suffixe « Voix » = avec voix off
sh scripts/campagne3-stills.sh Campagne3Vertical <dossier> 0100 0318   # images fixes de contrôle
```

Les rendus passent par le Chrome installé : le navigateur embarqué de Remotion peut rester bloqué (« Waiting for root component to load »). Zones sûres : `showSafeZone: true` dans le studio.

Ne pas remettre de calques 3D CSS (`preserve-3d`) dans `World.tsx` : Chrome ne les peignait pas tous à temps et le film clignotait. La perspective y est calculée. Chrome rate encore parfois une image quand la carte graphique est chargée : `campagne3-render.mjs` rend donc chaque film deux fois, compare les images, refait à part celles qui diffèrent et refuse d'encoder si l'une d'elles ne concorde pas.

## Livrables (`out/campagne-3/`)

| Fichier | Format | Durée |
|---|---|---|
| `ma-caisse-campagne3-vertical-35s.mp4` | 1080 × 1920 | 35 s |
| `ma-caisse-campagne3-carre-35s.mp4` | 1080 × 1080 | 35 s |
| `ma-caisse-campagne3-horizontal-35s.mp4` | 1920 × 1080 | 35 s |
| `ma-caisse-campagne3-vertical-15s.mp4` | 1080 × 1920 | 15 s |
| `ma-caisse-campagne3-statut-whatsapp-30s.mp4` | 1080 × 1920 | 30 s |
| `ma-caisse-campagne3-miniature-verticale.png` / `-horizontale.png` | 1080 × 1920 / 1280 × 720 | — |

Ces vidéos sont **sans voix off**. Les versions avec voix portent le suffixe `-voix.mp4` ; leurs sous-titres sont incrustés et aussi fournis en `ma-caisse-campagne3-{35,30,15}s.srt`.

## Code (`src/campagne3/`)

- `cuts.json` : les trois montages ; `cuts.ts` relie chaque image du montage à celle de la scène. La musique lit le même fichier : relancer `c3:audio` après une modification.
- `World.tsx` : la boutique ; `scenes.tsx` : les 7 scènes ; `Film.tsx` : raccords et bande-son ; `layout.ts` : positions par format.

## Fidélité à l'application (1.8.1, formule Découverte)

- Montré hors ligne : panier, encaissement en espèces, baisse du stock, ticket Bluetooth « PROVISOIRE ». Le reçu PDF est grisé, comme dans l'app.
- « Suivez votre stock » et non « Gérez » : l'ajustement manuel du stock demande Internet.
- Les ventes ne passent à « Envoyée » qu'à leur arrivée, et « Tout est envoyé » n'apparaît qu'après la dernière.
- Aucun paiement Mobile Money n'est montré : l'option est visible sur l'écran d'encaissement, mais la vente est en espèces.
- Écart volontaire : les temps de synchronisation sont raccourcis. Boutique et montants sont fictifs.

## Musique, sons et licences

- Musique et effets : compositions originales synthétisées par `scripts/campagne3-music.mjs` et `scripts/campagne3-sfx.mjs` (balafon, cloche, congas, basse, 12/8 à 90 BPM, ré majeur). Aucun échantillon tiers, coût 0.
- Signature : quatre notes qui descendent avec les barres du réseau, puis une cinquième, chaude, sur le logo.
- Illustrations : dessinées en code pour ce film. Polices et badges : ceux des campagnes précédentes, mêmes conditions.
- Voix off : Qwen3-TTS (Apache 2.0, coût 0), sur le Mac. La référence `voix/campagne3/awa-reference.wav` est elle-même une voix de synthèse.
- Signaler une voix de synthèse là où la plateforme publicitaire le demande.

# Voix off automatique (toutes campagnes)

`scripts/voix-off.py` lit un script Markdown, crée la voix, garde pour chaque phrase la prise la plus fidèle (contrôle par transcription), règle le niveau, et écrit les sons, les sous-titres et le calage.

```bash
uv run scripts/voix-off.py campagne3                  # tout ; 2 s si seul le calage a changé
uv run scripts/voix-off.py campagne3 --phrases 4      # une phrase
uv run scripts/voix-off.py campagne3 --refaire        # nouvelles prises
uv run scripts/voix-off.py campagne3 --moteur fichiers   # sons fournis dans voix/campagne3/prises/
```

Premier lancement : environ 4,5 Go de modèles à télécharger, puis tout fonctionne sur le Mac (puce Apple).

**Nouvelle campagne :** copier `voix/campagne3/` en `voix/<campagne>/`, adapter `voix.json` et écrire le script Markdown (tableau N°, phrase, durée). Dans `montages`, `debut` et `fin` bornent chaque phrase, en secondes ; `reperes` allonge un silence pour qu'un mot tombe sur une image (`["suivez", 16.7]`). Le script s'arrête si une phrase est mal prononcée ou dépasse sa place. Côté Remotion, reprendre `src/campagne3/Voix.tsx` (son, sous-titres, baisse de la musique).

**Services en ligne**, vérifiés le 21 décembre 2026, aucun souscrit :

| Service | Accent ivoirien | Usage publicitaire | Coût |
|---|---|---|---|
| Azure Speech F0 | Non : pas de voix `fr-CI` | Non (droits réservés à l'offre payante) | 0 |
| Azure Speech S0 | Non : pas de voix `fr-CI` | Oui | 15 $ par million de caractères |
| ElevenLabs gratuit | À tester (Voice Design) | Non | 0 |
| ElevenLabs Starter | À tester (Voice Design) | Oui | 6 $ par mois |

Avec un service en ligne : déposer ses fichiers dans `prises/` et utiliser le moteur `fichiers`, ou ajouter une fonction dans `MOTEURS`, avec la clé dans une variable d'environnement, jamais dans le projet.

## Tutoriel vidéo

Captures réelles de l'app commentées par une voix de synthèse. Textes et scénario : `docs/tutoriel/`.

| Étape | Commande |
| --- | --- |
| Copies de montage des captures | `scripts/tutoriel-ecrans.sh` |
| Voix (`HF_HOME` et `UV_CACHE_DIR` dans `out/modeles`) | `uv run scripts/voix-off.py tutoriel` |
| Montage calé sur la voix | `python3 scripts/tutoriel-montage.py` |
| Une image par phrase, pour contrôle | `node scripts/tutoriel-controle.mjs <dossier>` |
| Toutes les vidéos, sous-titres et textes | `caffeinate -is scripts/tutoriel-livrables.sh` |

- Les captures brutes (`out/tutoriel/captures-brutes`) et les vidéos ne sont pas dans git : les sauvegarder à part. Celles du chapitre 2 montrent une adresse e-mail.
- Après une nouvelle voix, refaire les fichiers `voix/tutoriel/flac` à partir de `public/audio/tutoriel/voix`.
- Modifier `docs/tutoriel/NARRATION.md` pour changer une phrase, `scripts/tutoriel-montage.py` pour changer une image.
