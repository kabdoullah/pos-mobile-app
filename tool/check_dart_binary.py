#!/usr/bin/env python3
"""Vérifie qu'un AAB ou un APK contient le code Dart qui vient d'être compilé.

La 1.8.0+16 a été publiée avec le binaire Dart de la 1.7.1 : Gradle avait
gardé un ancien libapp.so dans ses sorties intermédiaires. Le build-id ELF
est conservé quand les symboles sont retirés : il doit être le même dans
l'artefact et dans la sortie du compilateur.

Usage : check_dart_binary.py <artefact.aab|.apk> <build/app/intermediates/flutter/prodRelease>
"""

import re
import struct
import sys
import zipfile
from pathlib import Path


def build_id(data: bytes) -> str:
    """Build-id GNU d'un binaire ELF petit-boutiste (32 ou 64 bits)."""
    if data[:4] != b"\x7fELF":
        raise ValueError("pas un binaire ELF")
    is64 = data[4] == 2
    if is64:
        (phoff,) = struct.unpack_from("<Q", data, 32)
        phentsize, phnum = struct.unpack_from("<HH", data, 54)
    else:
        (phoff,) = struct.unpack_from("<I", data, 28)
        phentsize, phnum = struct.unpack_from("<HH", data, 42)
    for i in range(phnum):
        base = phoff + i * phentsize
        if struct.unpack_from("<I", data, base)[0] != 4:  # PT_NOTE
            continue
        if is64:
            (pos,), (size,) = (struct.unpack_from("<Q", data, base + o) for o in (8, 32))
        else:
            (pos,), (size,) = (struct.unpack_from("<I", data, base + o) for o in (4, 16))
        end = pos + size
        while pos + 12 <= end:
            namesz, descsz, kind = struct.unpack_from("<III", data, pos)
            name = data[pos + 12 : pos + 12 + namesz]
            desc = pos + 12 + (namesz + 3) // 4 * 4
            if kind == 3 and name == b"GNU\0":
                return data[desc : desc + descsz].hex()
            pos = desc + (descsz + 3) // 4 * 4
    raise ValueError("build-id absent")


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2
    artifact, compiled = Path(sys.argv[1]), Path(sys.argv[2])
    ok = True
    found = 0
    with zipfile.ZipFile(artifact) as archive:
        for name in sorted(archive.namelist()):
            match = re.fullmatch(r"(?:base/)?lib/([^/]+)/libapp\.so", name)
            if match is None:
                continue
            found += 1
            abi = match[1]
            packaged = build_id(archive.read(name))
            expected = build_id((compiled / abi / "app.so").read_bytes())
            same = packaged == expected
            ok = ok and same
            print(f"{'OK    ' if same else 'ÉCHEC '} {abi} : artefact {packaged}, compilé {expected}")
    if found == 0:
        print("ÉCHEC : aucun libapp.so dans l'artefact", file=sys.stderr)
        return 1
    if not ok:
        print(
            "ÉCHEC : l'artefact contient un ancien code Dart. Ne pas le publier : "
            "`make clean`, puis reconstruire.",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
