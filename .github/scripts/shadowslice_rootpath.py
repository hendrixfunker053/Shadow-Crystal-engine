#!/usr/bin/env python3
"""Configura Shadow Slice para utilizar sus assets."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
SUBMODULE = ROOT / "vslice_assets"

if not SUBMODULE.is_dir() or not any(SUBMODULE.iterdir()):
    raise FileNotFoundError(
        f"No se encontró el submódulo V-Slice o está vacío: {SUBMODULE}"
    )

# Buscar la plantilla en las ubicaciones habituales de Haxelib.
search_dirs = [
    ROOT,
    ROOT / "vslice_engine",
    Path.home() / "haxelib",
    Path.home() / ".haxelib",
]

files = set()
for directory in search_dirs:
    if directory.is_dir():
        files.update(directory.rglob("ManifestResources.hx"))

if not files:
    raise RuntimeError(
        "No se encontró ManifestResources.hx. "
        "Revisa la instalación de Haxelib."
    )

# Se inserta justo antes de "if (rootPath == null)": ahi la plantilla decide la carpeta.
pattern = re.compile(r'^([ \t]*)(if\s*\(\s*rootPath\s*==\s*null\s*\))', re.M)
MARK = 'rootPath = "shadowslice/";'

patched = 0
for path in sorted(files):
    content = path.read_text(encoding="utf-8")
    if MARK in content:
        patched += 1
        print("Ya parcheado:", path)
        continue

    new_content, count = pattern.subn(
        lambda m: f'{m[1]}#if android\n{m[1]}if (rootPath == null) {MARK}\n{m[1]}#end\n{m[0]}',
        content, count=1
    )
    if count:
        path.write_text(new_content, encoding="utf-8")
        patched += 1
        print("Parcheado:", path)

if not patched:
    for path in sorted(files):
        print("=====", path)
        print(path.read_text(encoding="utf-8")[:5000])
    raise RuntimeError("Ninguna plantilla coincide; arriba está su contenido.")

print(f"Shadow Slice configurado en {patched} plantilla(s).")
