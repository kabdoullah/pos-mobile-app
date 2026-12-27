# /// script
# requires-python = ">=3.12,<3.13"
# dependencies = ["mlx-audio==0.6.12", "mlx-whisper==0.4.3", "soundfile==0.14.0", "numpy"]
# ///
"""Voix off automatique, réutilisable d'une campagne à l'autre.

Usage : uv run scripts/voix-off.py campagne3 [--moteur qwen|fichiers] [--phrases 1,4] [--refaire]

Lit voix/<campagne>/voix.json (moteur, montages) et le tableau des phrases du script Markdown
(« | N° | Phrase | Durée | … | »), puis, pour chaque phrase :
  1. obtient plusieurs prises auprès du moteur ;
  2. les transcrit et garde la plus fidèle au texte et à la durée visée ;
  3. coupe les silences, règle le niveau, accélère un peu (15 % au plus) si le montage l'exige ;
  4. écrit le son, les repères et sous-titres pour Remotion, et un fichier .srt par montage.

Moteurs :
  qwen      Qwen3-TTS sur ce Mac (Apache 2.0, gratuit), voix imitée d'un échantillon de référence.
            La référence doit être une voix de synthèse, ou une vraie voix avec accord écrit.
  fichiers  Sons déjà prêts : voix/<campagne>/prises/<N°>.wav (ou 1a.mp3, 1b.m4a… pour plusieurs prises) :
            enregistrement réel, ou fichiers téléchargés d'un service dont la licence le permet.
Pour ajouter un moteur en ligne : une fonction (phrase, dossier) -> liste de fichiers, dans MOTEURS.
"""
import argparse, difflib, hashlib, json, re, subprocess, sys, unicodedata
from pathlib import Path

import numpy as np
import soundfile as sf

RACINE = Path(__file__).resolve().parent.parent
SR = 48000
ACCELERATION_MAX = 1.15
WHISPER = "mlx-community/whisper-large-v3-turbo"
QWEN = "mlx-community/Qwen3-TTS-12Hz-1.7B-Base-8bit"
NBSP = "\u00a0"


def lire_phrases(md: Path) -> dict[int, dict]:
    phrases = {}
    for n, texte, duree in re.findall(r"^\|\s*(\d+)\s*\|\s*(.+?)\s*\|\s*([\d,.]+)\s*s\s*\|", md.read_text(), re.M):
        phrases[int(n)] = {"n": int(n), "texte": texte, "duree": float(duree.replace(",", "."))}
    if not phrases:
        sys.exit(f"Aucune phrase trouvée dans {md}")
    return phrases


# ---------------------------------------------------------------- moteurs

_qwen = None


def moteur_qwen(cfg, phrase, dossier: Path):
    global _qwen
    import mlx.core as mx
    q = cfg["qwen"]
    ref = cfg["dossier"] / q["reference"]
    cle = hashlib.sha1((phrase["texte"] + q["texte"] + QWEN).encode() + ref.read_bytes()).hexdigest()[:10]
    prises = []
    for graine in range(1, cfg.get("prises_par", {}).get(str(phrase["n"]), cfg.get("prises", 4)) + 1):
        f = dossier / f"{phrase['n']}-{cle}-{graine}.wav"
        if cfg["refaire"] or not f.exists():
            if _qwen is None:
                from mlx_audio.tts.utils import load_model
                _qwen = load_model(QWEN)
            mx.random.seed(graine)
            r = list(_qwen.generate(text=phrase["texte"], ref_audio=str(ref), ref_text=q["texte"], lang_code="French", verbose=False))
            sf.write(f, np.concatenate([np.array(x.audio).reshape(-1) for x in r]), r[0].sample_rate)
        prises.append(f)
    return prises


def moteur_fichiers(cfg, phrase, dossier: Path):
    d = cfg["dossier"] / "prises"
    prises = sorted(f for f in d.glob(f"{phrase['n']}*") if re.fullmatch(rf"{phrase['n']}[a-z]?\.(wav|mp3|m4a|aac|flac)", f.name))
    if not prises:
        sys.exit(f"Aucune prise pour la phrase {phrase['n']} dans {d}")
    return prises


MOTEURS = {"qwen": moteur_qwen, "fichiers": moteur_fichiers}

# ---------------------------------------------------------------- son


def charger(f: Path) -> np.ndarray:
    """Son mono 48 kHz, sans grondement."""
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-af", "highpass=f=70", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).copy()


def niveaux(a: np.ndarray) -> np.ndarray:
    n = SR // 100
    return np.array([np.sqrt(np.mean(a[i : i + n] ** 2) + 1e-12) for i in range(0, len(a) - n, n)])


def couper(a: np.ndarray) -> np.ndarray:
    e = niveaux(a)
    actif = np.where(e > np.percentile(e, 95) * 0.03)[0]
    d, f = max(0, actif[0] * SR // 100 - int(0.04 * SR)), min(len(a), (actif[-1] + 1) * SR // 100 + int(0.12 * SR))
    b = a[d:f].copy()
    m = int(0.01 * SR)
    b[:m] *= np.linspace(0, 1, m)
    b[-4 * m :] *= np.linspace(1, 0, 4 * m)
    return b


def finir(a: np.ndarray, vitesse: float, sortie: Path) -> None:
    """Compression douce, niveau commun à toutes les phrases (−19 dBFS sur les passages parlés), limiteur."""
    filtres = ["acompressor=threshold=-22dB:ratio=2.5:attack=8:release=120"] + ([f"atempo={vitesse:.4f}"] if abs(vitesse - 1) > 0.001 else [])
    r = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af", ",".join(filtres), "-f", "f32le", "-"], input=a.astype(np.float32).tobytes(), capture_output=True, check=True)
    b = np.frombuffer(r.stdout, np.float32)
    e = niveaux(b)
    b = b * (10 ** (-19 / 20) / np.sqrt(np.mean(e[e > e.max() * 0.1] ** 2)))
    sortie.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af", "alimiter=limit=0.7:level=disabled", str(sortie)], input=b.astype(np.float32).tobytes(), check=True)


# ---------------------------------------------------------------- texte


def lettres(s: str) -> str:
    s = "".join(c for c in unicodedata.normalize("NFD", s.lower()) if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]", "", s)


def chiffres(s: str) -> str:
    """Petits nombres en chiffres : la transcription écrit « 4 » pour « quatre »."""
    noms = {"deux": "2", "trois": "3", "quatre": "4", "cinq": "5", "six": "6", "sept": "7", "huit": "8"}
    return re.sub(r"\b(" + "|".join(noms) + r")\b", lambda m: noms[m[0].lower()], s, flags=re.I)


def transcrire(f: Path, memoire: Path) -> list[dict]:
    """Mots entendus et leurs instants ; gardés en mémoire tant que le son ne change pas."""
    cle = hashlib.sha1(WHISPER.encode() + sf.read(f, dtype="float32")[0].tobytes()).hexdigest()
    cache = memoire / f"{cle}.json"
    if not cache.exists():
        import mlx_whisper
        r = mlx_whisper.transcribe(str(f), path_or_hf_repo=WHISPER, language="fr", word_timestamps=True)
        memoire.mkdir(parents=True, exist_ok=True)
        cache.write_text(json.dumps([{"mot": w["word"], "de": float(w["start"]), "a": float(w["end"])} for s in r["segments"] for w in s["words"]]))
    return json.loads(cache.read_text())


def caler(texte: str, entendus: list[dict], duree: float) -> list[dict]:
    """Donne un début et une fin à chaque mot du script, d'après les mots entendus (interpolation sur les lettres)."""
    x, t, pos = [0.0], [entendus[0]["de"]], 0
    total = sum(len(lettres(w["mot"])) for w in entendus)
    for w in entendus:
        k = len(lettres(w["mot"]))
        x += [(pos + 0.01) / total, (pos + k) / total]
        t += [w["de"], w["a"]]
        pos += k
    mots = re.sub(r" ([!?;:»])", NBSP + r"\1", texte).split(" ")
    n, pos, res = len(lettres(texte)), 0, []
    for m in mots:
        k = len(lettres(m))
        res.append({"mot": m, "de": float(np.interp((pos + 0.02) / n, x, t)), "a": min(duree, float(np.interp((pos + k) / n, x, t)))})
        pos += k
    return res


def sous_titres(mots: list[dict], maxi: int = 30) -> list[dict]:
    """Une proposition par sous-titre ; une proposition trop longue est coupée près du milieu, de préférence avant un mot de liaison."""
    long = lambda g: len(" ".join(x["mot"] for x in g))
    groupes, g = [], []
    for m in mots:
        g.append(m)
        if re.search(r"[,.!?…]$", m["mot"]) and long(g) >= 9:
            groupes.append(g)
            g = []
    if g:
        groupes.append(g)

    def couper_groupe(g):
        if long(g) <= maxi or len(g) < 2:
            return [g]
        liaison = {"et", "en", "de", "pour", "avec", "dans", "sur", "ou", "mais", "que", "qui"}
        k = min(range(1, len(g)), key=lambda k: abs(long(g[:k]) - long(g[k:])) - (12 if g[k]["mot"] in liaison else 0))
        return couper_groupe(g[:k]) + couper_groupe(g[k:])

    return [{"texte": " ".join(x["mot"] for x in p), "de": round(p[0]["de"], 3), "a": round(p[-1]["a"], 3)} for g in groupes for p in couper_groupe(g)]


def poser(a: np.ndarray, mots: list[dict], debut: float, reperes: list) -> tuple[np.ndarray, list[dict]]:
    """Allonge les silences avant certains mots pour qu'ils tombent à l'instant voulu du film."""
    mots = [dict(m) for m in mots]
    fondu = int(0.006 * SR)
    for mot, instant in reperes:
        k = next(i for i, m in enumerate(mots) if i and lettres(m["mot"]) == lettres(mot))
        ajout = instant - debut - mots[k]["de"]
        if ajout < 0:
            sys.exit(f"« {mot} » est déjà dit après {instant} s : avancer la phrase ou retarder le repère")
        d, f = int((mots[k - 1]["a"] - 0.08) * SR), int((mots[k]["de"] + 0.05) * SR)
        pas = SR // 200
        c = min(range(d, max(d + 1, f), pas), key=lambda x: float(np.mean(a[x : x + pas] ** 2))) + pas // 2
        g, dr = a[:c].copy(), a[c:].copy()
        g[-fondu:] *= np.linspace(1, 0, fondu)
        dr[:fondu] *= np.linspace(0, 1, fondu)
        a = np.concatenate([g, np.zeros(int(ajout * SR), a.dtype), dr])
        for m in mots[k:]:
            m["de"] += ajout
            m["a"] += ajout
    return a, mots


def heure(t: float) -> str:
    ms = round(t * 1000)
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}"


# ---------------------------------------------------------------- programme


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("campagne")
    ap.add_argument("--moteur", choices=MOTEURS)
    ap.add_argument("--phrases", help="numéros à refaire, séparés par des virgules")
    ap.add_argument("--refaire", action="store_true", help="ignore les prises déjà générées")
    o = ap.parse_args()
    dossier = RACINE / "voix" / o.campagne
    cfg = json.loads((dossier / "voix.json").read_text()) | {"dossier": dossier, "refaire": o.refaire}
    moteur = o.moteur or cfg["moteur"]
    phrases = lire_phrases(RACINE / cfg["script"])
    montages = cfg["montages"]
    utiles = sorted({p["phrase"] for m in montages.values() for p in m})
    choix = {int(x) for x in o.phrases.split(",")} if o.phrases else set(utiles)
    audio, code = RACINE / cfg["sorties"]["audio"], RACINE / cfg["sorties"]["code"]
    ancien = json.loads(code.read_text())["phrases"] if code.exists() else {}
    travail = RACINE / "out" / "voix" / o.campagne
    travail.mkdir(parents=True, exist_ok=True)
    memoire = travail / "transcriptions"

    resultat, erreurs = {}, []
    for n in utiles:
        if n not in choix and str(n) in ancien:
            resultat[str(n)] = ancien[str(n)]
            continue
        ph = phrases[n]
        place = min(p["fin"] - p["debut"] for m in montages.values() for p in m if p["phrase"] == n)
        notes = []
        for f in MOTEURS[moteur](cfg, ph, travail):
            son = couper(charger(f))
            essai = travail / "essai.wav"
            sf.write(essai, son, SR)
            entendu = "".join(w["mot"] for w in transcrire(essai, memoire)).strip()
            fidele = difflib.SequenceMatcher(None, lettres(chiffres(ph["texte"])), lettres(chiffres(entendu)), autojunk=False).ratio()
            d = len(son) / SR
            vitesse = max(1.0, d / place)
            note = fidele * 10 - abs(d - ph["duree"]) / ph["duree"] - (vitesse - 1) * 5
            notes.append((note, f, son, fidele, d, vitesse, entendu))
        note, f, son, fidele, d, vitesse, entendu = max(notes, key=lambda x: x[0])
        print(f"{n:>2} {f.name} fidélité {fidele:.2f}, {d:.2f} s (visé {ph['duree']}, place {place:.2f}), vitesse ×{vitesse:.2f} : {entendu}", flush=True)
        if fidele < 0.93:
            erreurs.append(f"phrase {n} : mal prononcée (« {entendu} »)")
        if vitesse > ACCELERATION_MAX:
            erreurs.append(f"phrase {n} : {d:.2f} s pour {place:.2f} s de place")
            continue
        if cfg.get("debit") and vitesse == 1:
            # Débit maximal en mots par minute (facultatif) : ralentit de 18 % au plus, sans changer la hauteur.
            vitesse = min(1.0, max(0.82, cfg["debit"] * d / 60 / len(ph["texte"].split())))
        sortie = audio / f"{n}.wav"
        finir(son, vitesse, sortie)
        duree = sf.info(sortie).duration
        resultat[str(n)] = {"texte": ph["texte"], "duree": round(duree, 3), "mots": [{**m, "de": round(m["de"], 3), "a": round(m["a"], 3)} for m in caler(ph["texte"], transcrire(sortie, memoire), duree)]}
    if erreurs:
        sys.exit("À corriger (texte, prises ou montage) :\n  " + "\n  ".join(erreurs))

    films = {}
    for k, m in montages.items():
        films[k] = []
        for p in m:
            r, nom = resultat[str(p["phrase"])], f"{p['phrase']}.wav"
            mots, duree = r["mots"], r["duree"]
            if p.get("reperes"):
                a, mots = poser(sf.read(audio / nom, dtype="float32")[0], mots, p["debut"], p["reperes"])
                nom, duree = f"{p['phrase']}-{k}s.wav", len(a) / SR
                sf.write(audio / nom, a, SR)
            if p["debut"] + duree > p["fin"] + 0.02:
                sys.exit(f"Montage {k} : la phrase {p['phrase']} finit à {p['debut'] + duree:.2f} s, au-delà de {p['fin']} s")
            films[k].append({"fichier": nom, "debut": p["debut"], "duree": round(duree, 3), "sousTitres": sous_titres(mots)})
        srt = RACINE / cfg["sorties"]["srt"].format(montage=k)
        srt.parent.mkdir(parents=True, exist_ok=True)
        blocs = [(p["debut"] + s["de"], p["debut"] + s["a"], s["texte"]) for p in films[k] for s in p["sousTitres"]]
        fins = [min(max(a, d + 0.7), blocs[i + 1][0] if i + 1 < len(blocs) else 1e9) for i, (d, a, _) in enumerate(blocs)]
        srt.write_text("\n".join(f"{i + 1}\n{heure(d)} --> {heure(fins[i])}\n{t}\n" for i, (d, _, t) in enumerate(blocs)))
    code.write_text(json.dumps({"moteur": moteur, "montages": films, "phrases": resultat}, ensure_ascii=False, indent=2) + "\n")
    print(f"✓ {len(resultat)} phrases, {len(montages)} montages")


main()
