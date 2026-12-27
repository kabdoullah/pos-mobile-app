#!/usr/bin/env python3
"""Captures du tutoriel vidéo, sur le téléphone branché en USB (Ma Caisse Dev, serveur de test).

  tutoriel-capture.py regler | remettre       réglages du téléphone pour filmer, puis retour à l'état d'avant
  tutoriel-capture.py ecran                   libellés et positions à l'écran
  tutoriel-capture.py filmer <chapitre> <scenario.json>

Un scénario est une liste d'actions, jouées pendant l'enregistrement :
  {"touche": "Encaisser"}         bouton dont le libellé contient ce texte ("exact": true pour l'égalité, "rang": 1 pour le 2e)
                                  "bas": true vise le bas du bloc (titre de section compris dans le libellé)
  {"champ": 0}                    n-ième champ de saisie visible
  {"ecrire": "Riz 1 kg"}          texte sans accent dans le champ actif
  {"glisser": [x1,y1,x2,y2,ms]}   {"retour": true}   {"clavier": false}   {"pause": 1.5}   {"attendre": "Vente enregistrée"}
  "masquer": true                 sur une action : passage à flouter au montage
Chaque prise donne une vidéo brute et un .json : instant (s) et position de chaque geste dans la vidéo.
"""
import json, re, shlex, struct, subprocess, sys, time
import xml.etree.ElementTree as ET
from pathlib import Path

APP = "ci.pos.macaisse.dev"
SORTIE = Path(__file__).resolve().parent.parent / "out" / "tutoriel"
FILM = "/sdcard/tutoriel-prise.mp4"
AVANT = SORTIE / "reglages-telephone-avant.json"
REGLAGES = {"system font_scale": "1.0", "system screen_off_timeout": "1800000", "global stay_on_while_plugged_in": "3"}


def sh(cmd: str) -> str:
    r = subprocess.run(["adb", "shell", cmd], capture_output=True, text=True, timeout=40)
    return r.stdout.strip()


def regler() -> None:
    if not AVANT.exists():  # jamais écrasé : c'est l'état d'origine
        etat = {k: sh(f"settings get {k}") for k in REGLAGES}
        etat |= {"nuit": sh("cmd uimode night").split(": ")[-1], "zen": sh("settings get global zen_mode")}
        AVANT.write_text(json.dumps(etat, indent=2))
    for k, v in REGLAGES.items():
        sh(f"settings put {k} {v}")
    sh("cmd uimode night no; cmd notification set_dnd none")
    time.sleep(3)  # l'app se redessine : sans attente, le fondu serait filmé
    print("téléphone prêt à filmer")


def remettre() -> None:
    etat = json.loads(AVANT.read_text())
    for k in REGLAGES:
        sh(f"settings put {k} {etat[k]}")
    sh(f"cmd uimode night {etat['nuit']}; cmd notification set_dnd {'off' if etat['zen'] == '0' else 'priority'}")
    ecarts = [k for k in REGLAGES if sh(f"settings get {k}") != etat[k]]
    if sh("settings get global zen_mode") != etat["zen"]:
        ecarts.append("ne pas déranger")
    if ecarts:
        sys.exit(f"non remis : {ecarts}")
    AVANT.unlink()
    print("téléphone remis comme avant")


def ecran() -> list[dict]:
    for _ in range(4):
        brut = sh("uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; cat /sdcard/ui.xml; rm -f /sdcard/ui.xml")
        if "<hierarchy" in brut:
            break
    else:
        sys.exit("écran illisible")
    vus = []
    for n in ET.fromstring(brut[brut.index("<"):]).iter("node"):
        nom = n.get("content-desc") or n.get("text") or n.get("hint") or ""
        champ = n.get("class", "").endswith("EditText")
        if nom or champ:
            x1, y1, x2, y2 = map(int, re.findall(r"-?\d+", n.get("bounds")))
            vus.append({"nom": nom, "champ": champ, "cadre": [x1, y1, x2, y2], "actif": n.get("enabled") == "true"})
    return vus


def trouver(nom: str, exact=False, rang=0) -> dict | None:
    ok = [e for e in [{**e, "nom": re.sub("[\u00a0\u202f]", " ", e["nom"])} for e in ecran()] if (e["nom"] == nom if exact else nom.lower() in e["nom"].lower())]
    return ok[rang] if len(ok) > rang else None


def instants_images(video: Path) -> list[int]:
    """Instants (ns, horloge monotone) des images, écrits par screenrecord dans la vidéo."""
    d = video.read_bytes()
    i = d.rfind(b"#VV1NSC0PET1ME2#")
    if i < 0:
        sys.exit("vidéo sans repères de temps")
    _, _, n = struct.unpack_from("<IQI", d, i + 16)
    return list(struct.unpack_from(f"<{n}Q", d, i + 32))


def horloge() -> int:
    return int(float(sh("cat /proc/uptime").split()[0]) * 1e9)


def filmer(chapitre: str, scenario: Path) -> None:
    if APP not in sh("dumpsys window | grep mCurrentFocus"):
        sys.exit(f"{APP} n'est pas à l'écran")
    actions = json.loads(scenario.read_text())
    dossier = SORTIE / "captures-brutes" / chapitre
    dossier.mkdir(parents=True, exist_ok=True)
    base = dossier / f"prise-{len(list(dossier.glob('prise-*.mp4'))) + 1}"
    film = subprocess.Popen(["adb", "shell", f"screenrecord --bit-rate 16000000 --time-limit 180 {FILM}"])
    time.sleep(1.5)
    gestes, echec = [], None
    for a in actions:
        geste = dict(a)
        if "attendre" in a:
            fin = time.time() + a.get("delai", 20)
            while not trouver(a["attendre"]) and time.time() < fin:
                pass
            if time.time() >= fin:
                echec = f"« {a['attendre']} » jamais affiché"
        elif "pause" in a:
            time.sleep(a["pause"])
        else:
            if "touche" in a or "champ" in a:
                if "champ" in a:
                    champs = [e for e in ecran() if e["champ"]]
                    e = champs[a["champ"]] if len(champs) > a["champ"] else None
                else:
                    e = trouver(a["touche"], a.get("exact", False), a.get("rang", 0))
                if e is None:
                    echec = f"« {a.get('touche', a.get('champ'))} » introuvable"
                    break
                x1, y1, x2, y2 = e["cadre"]
                geste |= {"x": (x1 + x2) // 2, "y": y2 - (y2 - y1) // (4 if a.get("bas") else 2), "cadre": e["cadre"]}
                cmd = f"input tap {geste['x']} {geste['y']}"
            elif "ecrire" in a:
                if not a["ecrire"].isascii():
                    sys.exit("texte accentué : à saisir à la main")
                cmd = "input text " + shlex.quote(a["ecrire"].replace(" ", "%s"))
            elif "glisser" in a:
                cmd = "input swipe " + " ".join(map(str, a["glisser"]))
            elif "clavier" in a:  # « Retour » clavier fermé ferait sortir de l'app
                if "mInputShown=true" not in sh("dumpsys input_method | grep mInputShown"):
                    continue
                cmd = "input keyevent 4"
            else:
                cmd = "input keyevent 4"
            t = sh(f"cat /proc/uptime; {cmd}; cat /proc/uptime").splitlines()
            geste |= {"de": float(t[0].split()[0]), "a": float(t[-1].split()[0])}
            time.sleep(a.get("apres", 0.8))
        gestes.append(geste)
        if echec:
            break
    time.sleep(1)
    sh("pkill -INT screenrecord")
    film.wait(timeout=15)
    video = base.with_suffix(".mp4")
    subprocess.run(["adb", "pull", FILM, str(video)], check=True, capture_output=True)
    sh(f"rm -f {FILM}")
    im = instants_images(video)
    for g in gestes:
        for k in ("de", "a"):
            if k in g:
                g[k] = round(g[k] - im[0] / 1e9, 3)
    base.with_suffix(".json").write_text(json.dumps({"scenario": scenario.name, "images": len(im), "duree": round((im[-1] - im[0]) / 1e9, 3), "echec": echec, "gestes": gestes}, ensure_ascii=False, indent=1))
    print(video, f"{(im[-1] - im[0]) / 1e9:.1f} s, {len(im)} images", f"ÉCHEC : {echec}" if echec else "ok")
    if echec:
        sys.exit(1)


if __name__ == "__main__":
    match sys.argv[1:]:
        case ["regler"]: regler()
        case ["remettre"]: remettre()
        case ["ecran"]:
            for e in ecran():
                print(e["cadre"], "[champ]" if e["champ"] else "", "" if e["actif"] else "[grisé]", repr(e["nom"]))
        case ["filmer", ch, sc]: filmer(ch, Path(sc))
        case _: sys.exit(__doc__)
