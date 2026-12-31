#!/usr/bin/env python3
"""Configura Shadow Slice para utilizar los assets del submódulo V-Slice."""

from pathlib import Path
import glob
import re

ROOT = Path(__file__).resolve().parents[2]
SUBMODULE = ROOT / "vslice_assets"

if not SUBMODULE.is_dir():
    raise FileNotFoundError(
        f"No se encontró el submódulo V-Slice: {SUBMODULE}"
    )

if not any(SUBMODULE.iterdir()):
    raise RuntimeError("El submódulo vslice_assets está vacío.")

done = 0

for path in glob.glob(str(ROOT / ".haxelib/**/ManifestResources.hx"), recursive=True):
    p = Path(path)
    s = p.read_text(encoding="utf-8")

    pattern = (
        r'^([ \t]*)(Assets\.defaultRootPath\s*=\s*rootPath;)'
    )

    replacement = (
        r'\1#if android\n'
        r'\1rootPath = "shadowslice/";\n'
        r'\1#end\n'
        r'\1\2'
    )

    new, n = re.subn(pattern, replacement, s, flags=re.M)

    if n:
        p.write_text(new, encoding="utf-8")
        print(f"Parcheado: {p}")
        done += n

if done == 0:
    raise RuntimeError(
        "No se encontró la plantilla ManifestResources.hx "
        "o ya estaba parcheada."
    )

print(f"Shadow Slice configurado correctamente: {done} parche(s).")
print(f"Submódulo V-Slice: {SUBMODULE}")
