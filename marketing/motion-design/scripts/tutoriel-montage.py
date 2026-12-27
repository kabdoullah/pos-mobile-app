#!/usr/bin/env python3
"""Plan de montage du tutoriel : associe chaque phrase de NARRATION.md à des extraits des captures.

Usage : python3 scripts/tutoriel-montage.py     → src/tutoriel/montage.json
Les durées viennent de src/tutoriel/voix.json (voix générée), sinon de l'estimation du script.
PLAN[phrase] = (consigne affichée, [(prise, début, fin)…], cadrage)
  cadrage : None = suit les appuis, "R" = suit les appuis puis recule pour montrer le résultat, "P" = téléphone entier, nombre = zoom centré sur cette hauteur de l'écran (px, 0–2400)
"""
import json, re
from pathlib import Path

R = Path(__file__).resolve().parent.parent
FPS, HAUT = 30, 88  # HAUT : bande retirée par tutoriel-ecrans.sh
CARTON, PAUSE, FIN = 2.3, 0.8, 1.2
VITESSE_MAX = 3.2  # au-delà, la phrase dure plus longtemps que la voix
# Instant (s, dans la phrase) de chaque appui de l'extrait, pour qu'il tombe quand la voix le dit.
CALAGE = {
    205: [0.7], 501: [3.6], 502: [0.6, 5.2, 6.9], 602: [0.5, 1.9, 3.9], 603: [0.5, 2.6], 606: [0.5, 4.4, 5.6], 704: [2.4],
    801: [1.7], 804: [3.0], 805: [1.7], 902: [5.4], 906: [5.6], 1001: [3.8], 1004: [4.4], 1101: [2.8], 1103: [4.6],
    1104: [0.6], 1204: [7.3], 1206: [2.7, 4.5], 1302: [1.5], 1601: [3.7], 1604: [3.0, 4.3], 1701: [2.3, 3.6],
}

PLAN = {
    101: ("", [("14-1", 0, 1)], "P"),
    102: ("Vos ventes, votre stock, votre argent", [("08-1", 13.5, 19), ("06-2", 29, 32), ("13-3", 4, 7)], "P"),
    103: ("Une journée à la Boutique Aya", [("14-1", 0, 1)], 420),
    104: ("Faites pause quand vous voulez", [("14-1", 7.5, 15)], "P"),
    201: ("Touchez « Créer un compte »", [("02-1", 1, 6.5)], None),
    202: ("Votre numéro, puis votre e-mail", [("02-1", 12, 21)], None),
    203: ("Un mot de passe, écrit deux fois", [("02-1", 21, 22.5)], 1350),
    204: ("Le nom de votre boutique", [("02-2", 4, 13)], None),
    205: ("Un code secret de 6 chiffres", [("02-2", 18.5, 23)], None),
    206: ("Votre boutique est prête", [("02-3", 2, 4)], "P"),
    301: ("Cinq boutons en bas de l'écran", [("03-1", 1, 3)], 2000),
    302: ("Accueil et Vendre", [("03-1", 5.5, 11)], None),
    303: ("Stock et Historique", [("03-1", 11.8, 22)], None),
    304: ("Paramètres, puis retour à Accueil", [("03-1", 23.2, 34)], None),
    401: ("Rangez par familles", [("04-1", 0, 3)], "P"),
    402: ("Stock → ⋮ → Catégories", [("04-1", 4.7, 17)], None),
    403: ("Ajoutez « Boissons »", [("04-1", 21, 33.5)], "R"),
    404: ("Puis Alimentation et Entretien", [("04-2", 3.8, 31)], "R"),
    501: ("Touchez « Ajouter un produit »", [("05-1", 4, 9)], "R"),
    502: ("Le nom et la catégorie", [("05-1", 10.5, 24)], None),
    503: ("Prix d'achat : ce que vous payez", [("05-1", 25, 29.5)], None),
    504: ("Prix de vente : ce que paie le client", [("05-1", 30.5, 37)], None),
    505: ("Stock initial : ce que vous avez", [("05-1", 37.8, 42.5)], None),
    506: ("Seuil d'alerte : pour être prévenu", [("05-1", 43.2, 49)], None),
    507: ("Touchez « Enregistrer le produit »", [("05-1", 49.8, 55)], "R"),
    508: ("Répétez pour vos autres produits", [("05-2", 3, 14), ("05-3", 118, 124.5)], "P"),
    601: ("12 bouteilles à ajouter", [("06-2", 1, 4.5)], 700),
    602: ("Le produit → « Ajuster le stock »", [("06-2", 4.8, 17.3)], None),
    603: ("Écrivez 12 : de 24 à 36", [("06-2", 18.8, 28)], None),
    604: ("Touchez « Ajouter 12 au stock »", [("06-2", 28.5, 36)], "R"),
    605: ("Cassé, périmé, volé : « Sortie »", [("06-2", 17.2, 18.4)], 1050),
    606: ("Surveillez Stock bas et Ruptures", [("06-3", 5, 19.5)], "R"),
    701: ("Le matin, ouvrez la caisse", [("07-1", 1, 4)], 500),
    702: ("Comptez billets et pièces", [("07-1", 4.8, 17), ("07-1", 28, 42)], None),
    703: ("Ou « Total seulement »", [("07-1", 41, 42)], 620),
    704: ("Touchez « Ouvrir avec 10 000 FCFA »", [("07-1", 42, 45)], "R"),
    801: ("Touchez « Vendre »", [("08-1", 7.8, 11)], "R"),
    802: ("Touchez chaque article", [("08-1", 13.3, 35)], None),
    803: ("« − » pour corriger", [("08-2", 2, 7.5)], None),
    804: ("Affichage en grille", [("08-3", 6.5, 11.8)], None),
    805: ("Cherchez par le nom", [("08-3", 15.3, 21)], None),
    806: ("Le total s'affiche en bas", [("08-2", 7.5, 9)], 2000),
    901: ("Touchez « Encaisser »", [("09-1", 4.5, 9)], None),
    902: ("Le client donne 5 000", [("09-1", 10.6, 14)], None),
    903: ("À rendre : 1 200 FCFA", [("09-1", 16, 23.5)], "R"),
    904: ("Mobile money → Wave", [("09-2", 18.8, 27.5), ("09-3", 4.8, 7.5)], None),
    905: ("Ma Caisse ne reçoit pas l'argent", [("09-3", 7.5, 8.5)], 1450),
    906: ("Vérifiez l'argent, puis validez", [("09-3", 8.6, 21)], "R"),
    1001: ("« Envoyer par WhatsApp »", [("10-1", 5, 9)], None),
    1002: ("Son numéro, ou un contact", [("10-1", 9.5, 13.5)], 1250),
    1003: ("Ou un reçu en PDF", [("09-3", 21, 22)], 1950),
    1004: ("Paramètres → Imprimante", [("10-2", 3.5, 9.5)], "R"),
    1101: ("Touchez « Historique »", [("11-1", 7.5, 11.5)], "R"),
    1102: ("Choisissez une période", [("11-1", 12.6, 20)], None),
    1103: ("Cherchez un produit ou un montant", [("11-1", 20.7, 27)], None),
    1104: ("Touchez la vente", [("11-1", 28, 31)], "R"),
    1201: ("Un article revient", [("12-1", 0, 2)], "P"),
    1202: ("« Retourner des articles »", [("12-1", 2.7, 11)], None),
    1203: ("Combien d'articles ?", [("12-1", 13, 17.5), ("12-2", 4, 8.5)], None),
    1204: ("Revendable ou Endommagé", [("12-3", 4, 8.5)], "R"),
    1205: ("La raison et le remboursement", [("12-3", 13.8, 28)], None),
    1206: ("Rendez l'argent, cochez, enregistrez", [("12-4", 4.5, 15)], "R"),
    1301: ("Notez chaque sortie d'argent", [("14-1", 0, 1)], 1500),
    1302: ("Touchez « Entrée / sortie »", [("13-1", 7.8, 12.5)], "R"),
    1303: ("Sortie de 1 500 FCFA", [("13-2", 4.2, 19), ("13-3", 3.6, 8.5)], "R"),
    1304: ("Même geste avec « Entrée »", [("13-3", 10, 12)], 1950),
    1401: ("Touchez « Accueil »", [("14-1", 0, 1.5)], "P"),
    1402: ("L'argent des ventes du jour", [("14-1", 1, 2)], 420),
    1403: ("Le bénéfice estimé", [("14-1", 2, 3)], 950),
    1404: ("Loyer et transport non retirés", [("14-1", 3, 4)], 950),
    1405: ("Ventes et moyens de paiement", [("14-1", 4, 5)], 1330),
    1501: ("Vendez comme d'habitude", [("15-1", 5, 21.5)], None),
    1502: ("La vente attend dans le téléphone", [("15-1", 22.8, 28)], None),
    1503: ("Elle part toute seule", [("15-2", 13, 15), ("15-3", 1, 4), ("15-4", 5, 12)], "P"),
    1504: ("Connectez-vous chaque semaine", [("15-4", 14, 21)], "R"),
    1601: ("Touchez « Clôturer »", [("16-1", 4.5, 10)], "R"),
    1602: ("Comptez le tiroir", [("16-2", 3.8, 23)], None),
    1603: ("Il manque 500 : recomptez", [("16-2", 29, 31)], 1350),
    1604: ("« Modifier », puis ajoutez la pièce", [("16-3", 4, 17.7)], None),
    1605: ("Caisse équilibrée", [("16-4", 0, 1.5)], 1350),
    1606: ("Clôturez, puis confirmez", [("16-4", 4, 7), ("16-5", 4.6, 12)], "R"),
    1701: ("Paramètres → Mon abonnement", [("17-1", 7, 16)], "R"),
    1702: ("Starter : 2 000 FCFA par mois", [("17-1", 17, 18)], 1950),
    1703: ("Quatre avantages", [("17-1", 20, 25)], 1300),
    1704: ("Vos données restent là", [("17-1", 27, 29)], "P"),
    1705: ("", [("14-1", 0, 1)], "P"),
}

# Bouton ou chiffre cité par la voix sans être touché : entouré sans doigt [x1, y1, x2, y2], dans l'image de montage.
REPERES = {
    301: [0, 2092, 1080, 2268], 605: [536, 883, 1034, 1014], 703: [535, 279, 1036, 407], 806: [383, 1904, 1037, 2062],
    1204: [44, 619, 367, 740, 1.9, 6.0],  # de 1,9 à 6 s
    1003: [45, 1917, 528, 2050], 1304: [45, 1950, 528, 2083], 1402: [16, 282, 1064, 508], 1403: [0, 792, 1080, 1006],
}


def regrouper(st: list[dict], maxi: int = 80) -> list[dict]:
    """Une phrase entière par sous-titre, tant qu'elle tient sur deux ou trois lignes."""
    res = []
    for x in st:
        if res and not re.search(r"[.!?]$", res[-1]["texte"]) and len(res[-1]["texte"]) + len(x["texte"]) < maxi:
            res[-1] = {"texte": res[-1]["texte"] + " " + x["texte"], "de": res[-1]["de"], "a": x["a"]}
        else:
            res.append(dict(x))
    return res


def typo(t: str) -> str:
    """Espaces insécables : guillemets, ponctuation double, milliers, flèches."""
    t = re.sub(r"« | »| (?=[:?!;/]|FCFA|francs)|(?<=\d) (?=\d{3})", lambda m: m[0].replace(" ", "\u00a0"), t)
    return t.replace(" →", "\u00a0→").replace("/ ", "/\u00a0")


# Versions verticales de moins de 60 s : titre d'accroche et phrases reprises du tutoriel.
VERTICALES = {
    "ajouter-un-produit": ("Ajouter un produit", [501, 502, 503, 504, 505, 506, 507]),
    "premiere-vente": ("Vendre et rendre la monnaie", [801, 802, 803, 806, 901, 902, 903]),
    "envoyer-un-recu": ("Envoyer le reçu par WhatsApp", [1001, 1002, 1003]),
    "faire-un-retour": ("Un client rapporte un article", [1201, 1202, 1203, 1204, 1205, 1206]),
    "vendre-sans-connexion": ("Vendre sans connexion", [1501, 1502, 1503, 1504]),
    "cloturer-la-caisse": ("Clôturer la caisse le soir", [1601, 1602, 1603, 1604, 1605, 1606]),
}

md = (R / "../../docs/tutoriel/NARRATION.md").read_text()
titres = {int(n): t for n, t in re.findall(r"^## (\d+)\. (.+)$", md, re.M)}
textes = {int(n): (t, float(d)) for n, t, d in re.findall(r"^\|\s*(\d+)\s*\|\s*(.+?)\s*\|\s*([\d.]+) s", md, re.M)}
vf = R / "src/tutoriel/voix.json"
voix = {}
if vf.exists():
    voix = {int(Path(p["fichier"]).stem): p for m in json.loads(vf.read_text())["montages"].values() for p in m}
assert set(PLAN) == set(textes), sorted(set(PLAN) ^ set(textes))
im = lambda s: round(s * FPS)


def gestes(prise: str, a: float, b: float) -> list[dict]:
    c, n = prise.split("-")
    f = next((R / "out/tutoriel/captures-brutes").glob(f"ch{c}-*/prise-{n}.json"))
    return [g for g in json.loads(f.read_text())["gestes"] if "x" in g and a <= g["de"] < b]


def appui(g: dict, f: int) -> dict:
    x1, y1, x2, y2 = g["cadre"]
    return {"f": f, "x": g["x"], "y": g["y"] - HAUT, "cadre": [x1, max(0, y1 - HAUT), x2, y2 - HAUT]}


def construire(titre: str, liste: list[int], carton: float) -> dict:
    """Enchaîne des phrases : extraits, appuis, caméra et sous-titres, en images."""
    t, camera, phrases = im(carton), [], []
    for n in liste:
        etape, extraits, cadrage = PLAN[n]
        parle = im(voix[n]["duree"] if n in voix else textes[n][1])
        total = sum(b - a for _, a, b in extraits)
        place = max(parle + im(PAUSE), im(total / VITESSE_MAX))
        clips, taps, x = [], [], 0
        if n in CALAGE:
            # Un morceau par appui : image fixe si la voix est en avance, lecture accélérée si elle est en retard.
            (prise, a, b), = extraits
            ici = gestes(prise, a, b)
            assert len(ici) == len(CALAGE[n]), (n, [g["de"] for g in ici])
            bornes = [a, *(g["de"] for g in ici), b]
            instants = [0, *(im(c) for c in CALAGE[n]), place]
            for k in range(len(bornes) - 1):
                part, source = instants[k + 1] - instants[k], bornes[k + 1] - bornes[k]
                vitesse = max(1.0, source * FPS / part)
                jeu = min(part, round(source * FPS / vitesse))
                dernier = k == len(bornes) - 2
                clips.append({"src": f"ch{prise}", "a": im(bornes[k]), "vitesse": round(vitesse, 4), "de": instants[k], "avant": 0 if dernier else part - jeu, "jeu": jeu, "duree": part})
            taps = [appui(g, f) for g, f in zip(ici, instants[1:])]
            extraits = []
        for k, (prise, a, b) in enumerate(extraits):
            part = place - x if k == len(extraits) - 1 else round(place * (b - a) / total)
            vitesse = max(1.0, (b - a) * FPS / part)
            jeu = min(part, round((b - a) * FPS / vitesse))
            avant = round((part - jeu) * 0.5)
            clips.append({"src": f"ch{prise}", "a": im(a), "vitesse": round(vitesse, 4), "de": x, "avant": avant, "jeu": jeu, "duree": part})
            taps += [appui(g, x + avant + round((g["de"] - a) * FPS / vitesse)) for g in gestes(prise, a, b)]
            x += part
        if cadrage == "P":
            camera.append({"f": t, "z": 0, "y": 1134})
        elif cadrage not in (None, "R"):
            camera.append({"f": t, "z": 1, "y": cadrage - HAUT})
        else:
            for i, g in enumerate(taps):
                debut = t if i == 0 else max(t + taps[i - 1]["f"] + 6, t + g["f"] - 26)
                camera.append({"f": debut, "z": 1, "y": g["y"]})
            if cadrage == "R":
                camera.append({"f": min(t + taps[-1]["f"] + 16, t + place - 20), "z": 0, "y": 1134})
        st = voix[n]["sousTitres"] if n in voix else [{"texte": textes[n][0], "de": 0, "a": textes[n][1]}]
        st = [{**x, "texte": typo(x["texte"])} for x in regrouper(st)]
        phrases.append({"n": n, "de": t, "duree": place, "parle": parle, "voix": n in voix, "etape": typo(etape), "repere": REPERES.get(n), "clips": clips, "taps": taps, "sousTitres": st})
        t += place
    # Pas de va-et-vient : un petit déplacement (moins de 380 px) ne bouge pas la caméra.
    utile = []
    for c in camera:
        if utile and c["z"] == utile[-1]["z"] and abs(c["y"] - utile[-1]["y"]) < 380:
            continue
        utile.append(c)
    return {"titre": titre, "duree": t + im(FIN), "appel": None, "phrases": phrases, "camera": utile}


chapitres = [{"n": ch, **construire(titre, sorted(k for k in PLAN if k // 100 == ch), CARTON if ch > 1 else 3.6)} for ch, titre in titres.items()]
chapitres[-1]["appel"] = chapitres[-1]["phrases"][-1]["de"]
verticales = []
for slug, (titre, liste) in VERTICALES.items():
    v = {"n": 0, "slug": slug, **construire(titre, liste, 1.6)}
    v["appel"] = v["duree"] - im(FIN) + 4
    v["duree"] += im(1.8)
    if v["duree"] > 60 * FPS:
        print(f"ATTENTION : {slug} dure {v['duree'] / FPS:.1f} s, plus de 60 s")
    verticales.append(v)
(R / "src/tutoriel").mkdir(exist_ok=True)
(R / "src/tutoriel/montage.json").write_text(json.dumps({"chapitres": chapitres, "verticales": verticales}, ensure_ascii=False, indent=1) + "\n")
rapides = [(p["n"], c["vitesse"]) for c0 in chapitres for p in c0["phrases"] for c in p["clips"] if c["vitesse"] > 2.6]
print("verticales :", ", ".join(f"{v['slug']} {v['duree'] / FPS:.0f} s" for v in verticales))
print(f"{len(voix)}/{len(textes)} phrases avec voix ; durée {sum(c['duree'] for c in chapitres) / FPS / 60:.1f} min ; extraits accélérés de plus de 2,6 fois : {rapides}")
