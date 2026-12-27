# /// script
# requires-python = ">=3.12,<3.13"
# dependencies = ["numpy", "soundfile==0.14.0"]
# ///
"""Bande-son du tutoriel : mêmes sons et mêmes volumes que SonChapitre et Musique (src/tutoriel/Film.tsx).

Usage : uv run scripts/tutoriel-son.py <sortie.wav> [numéro de chapitre]     (sans numéro : tutoriel complet)
"""
import json, subprocess, sys
from pathlib import Path

import numpy as np
import soundfile as sf

R = Path(__file__).resolve().parent.parent
SR, FPS, PAS = 48000, 30, 1600  # PAS : échantillons par image


def lire(f: Path) -> np.ndarray:
    # Un son mono est copié tel quel des deux côtés (« -ac 2 » le baisserait de 3 dB).
    voies = ["-af", "pan=stereo|c0=c0|c1=c0"] if sf.info(f).channels == 1 else []
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), *voies, "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).reshape(-1, 2)


chapitres = json.loads((R / "src/tutoriel/montage.json").read_text())["chapitres"]
if len(sys.argv) > 2:
    chapitres = [c for c in chapitres if c["n"] == int(sys.argv[2])]
total = sum(c["duree"] for c in chapitres)
son = np.zeros((total * PAS, 2), np.float32)


def poser(a: np.ndarray, image: int, maxi: int, volume: float = 1.0) -> None:
    d = image * PAS
    a = a[: min(maxi * PAS, len(son) - d)]
    son[d : d + len(a)] += a * volume


appui, theme = lire(R / "public/audio/sfx/tap.wav"), lire(R / "public/audio/music/ma-caisse-theme.wav")[: 1200 * PAS]
niveau, t = np.zeros(total + 1), 0
for c in chapitres:
    f, parole = np.arange(c["duree"]), c["phrases"][0]["de"]
    niveau[t : t + c["duree"]] = np.interp(f, [0, 8, parole - 10, parole + 4], [0.05, 0.2, 0.2, 0.05])
    for p in c["phrases"]:
        poser(lire(R / f"public/audio/tutoriel/voix/{p['n']}.wav"), t + p["de"], p["duree"] + 20)
        for a in p["taps"]:
            if a["f"] < p["duree"] + 20:
                poser(appui, t + p["de"] + a["f"], 12, 0.28)
    t += c["duree"]
niveau *= np.interp(np.arange(total + 1), [0, 10, total - 45, total - 2], [0, 1, 1, 0])
enveloppe = np.interp(np.arange(len(son)) / PAS, np.arange(total + 1), niveau)[:, None].astype(np.float32)
son += np.tile(theme, (len(son) // len(theme) + 1, 1))[: len(son)] * enveloppe
crete = float(np.abs(son).max())
sf.write(sys.argv[1], son, SR, subtype="FLOAT")
print(f"{total / FPS:.1f} s, crête {crete:.2f}")
