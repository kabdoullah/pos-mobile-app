#!/usr/bin/env python3
"""Sous-titres SRT, chapitres et textes de publication, calculés d'après src/tutoriel/montage.json.

Usage : python3 scripts/tutoriel-textes.py   → out/tutoriel/livrables/ et docs/tutoriel/YOUTUBE.md
"""
import json, re, unicodedata
from pathlib import Path

R = Path(__file__).resolve().parent.parent
OUT = R / "out/tutoriel/livrables"
m = json.loads((R / "src/tutoriel/montage.json").read_text())
FPS = 30


def slug(t: str) -> str:
    t = "".join(c for c in unicodedata.normalize("NFD", t.lower()) if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]+", "-", t).strip("-")


def heure(t: float) -> str:
    ms = round(t * 1000)
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}"


def srt(films: list[tuple[int, dict]], sortie: Path) -> None:
    blocs = [((d + p["de"]) / FPS + s["de"], (d + p["de"]) / FPS + s["a"], s["texte"]) for d, c in films for p in c["phrases"] for s in p["sousTitres"]]
    lignes = []
    for i, (de, a, texte) in enumerate(blocs):
        suivant = blocs[i + 1][0] if i + 1 < len(blocs) else 1e9
        a = min(max(a + 0.3, de + 1), suivant)
        assert a > de, (de, a, texte)
        mots, l1 = texte.split(" "), texte
        if len(texte) > 42:  # deux lignes équilibrées
            k = min(range(1, len(mots)), key=lambda k: abs(len(" ".join(mots[:k])) - len(" ".join(mots[k:]))))
            l1 = " ".join(mots[:k]) + "\n" + " ".join(mots[k:])
        lignes.append(f"{i + 1}\n{heure(de)} --> {heure(a)}\n{l1}\n")
    sortie.parent.mkdir(parents=True, exist_ok=True)
    sortie.write_text("\n".join(lignes))


t, films, reperes = 0, [], []
for c in m["chapitres"]:
    films.append((t, c))
    s = t // FPS
    reperes.append(f"{s // 60:02}:{s % 60:02} {c['titre']}")
    srt([(0, c)], OUT / f"chapitres/{c['n']:02}-{slug(c['titre'])}.srt")
    t += c["duree"]
srt(films, OUT / "tutoriel-complet.srt")
for v in m["verticales"]:
    srt([(0, v)], OUT / f"verticales/{v['slug']}.srt")
if any(c["duree"] < 10 * FPS for c in m["chapitres"]):
    raise SystemExit("Un chapitre dure moins de 10 s : YouTube refuserait les chapitres")

PLAY, APPLE = "https://play.google.com/store/apps/details?id=ci.pos.macaisse", "https://apps.apple.com/app/id6834899990"
LEGENDES = {
    "ajouter-un-produit": "Ajoutez vos produits et vos prix dans Ma Caisse. L'application calcule la différence entre le prix d'achat et le prix de vente.",
    "premiere-vente": "Votre client paie avec un billet de 5 000 ? Ma Caisse calcule la monnaie à rendre.",
    "envoyer-un-recu": "Envoyez le reçu à votre client par WhatsApp, juste après la vente.",
    "faire-un-retour": "Un client rapporte un article ? Voici comment noter le retour et le remboursement. (Abonnement Starter)",
    "vendre-sans-connexion": "Plus de connexion ? Continuez à vendre : les ventes partent toutes seules quand internet revient.",
    "cloturer-la-caisse": "Le soir, comptez votre tiroir et vérifiez que le compte est bon.",
}
nl = "\n"
(R / "../../docs/tutoriel/YOUTUBE.md").write_text(f"""# Textes de publication du tutoriel

Fichier écrit par `marketing/motion-design/scripts/tutoriel-textes.py` : les temps viennent du montage réel. Rien n'est publié automatiquement.

## Titre

Comment utiliser Ma Caisse ? Tutoriel complet pour les commerçants

## Description

```
Apprenez à utiliser Ma Caisse pas à pas : créer votre boutique, ajouter vos produits, vendre, rendre la monnaie, envoyer un reçu et vérifier votre caisse le soir.

Ce tutoriel est fait pour les commerçants qui débutent. Mettez la vidéo en pause et refaites chaque étape sur votre téléphone.

📲 Télécharger Ma Caisse
Android : {PLAY}
iPhone : {APPLE}

⏱️ Chapitres
{nl.join(reperes)}

💡 Bon à savoir
Ma Caisse note vos paiements mobile money, mais ne reçoit pas l'argent : vérifiez toujours votre téléphone avant de valider.
Les retours clients, les entrées et sorties d'argent, le comptage par billets et pièces et l'historique illimité font partie de l'abonnement Starter (2 000 FCFA par mois).

La boutique, les produits et les ventes montrés sont des exemples. La voix est une voix de synthèse.

#MaCaisse #Commerce #CotedIvoire
```

## Mots-clés

Ma Caisse, application de caisse, caisse enregistreuse, gestion de stock, commerçant, boutique, Côte d'Ivoire, Abidjan, FCFA, mobile money, Wave, Orange Money, reçu WhatsApp, tutoriel

## Fichiers à envoyer

- Vidéo : `tutoriel-complet.mp4`
- Miniature : `miniature-youtube.png` (1280×720)
- Sous-titres : `tutoriel-complet.srt` (français)

## Légendes des versions verticales

{nl.join(f"- **{v['slug']}.mp4** ({v['duree'] / FPS:.0f} s) : {LEGENDES[v['slug']]}" for v in m['verticales'])}
""")
print(f"durée {t // FPS // 60}:{t // FPS % 60:02}", *reperes, sep="\n")
