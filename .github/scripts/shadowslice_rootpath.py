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

pattern = re.compile(
    r'^([ \t]*)(Assets\.defaultRootPath\s*=\s*rootPath;)',
    re.M
)

patched = 0
already = 0

for path in files:
    content = path.read_text(encoding="utf-8")

    if 'rootPath = "shadowslice/";' in content:
        already += 1
        print("Ya parcheado:", path)
        continue

    new_content, count = pattern.subn(
        r'\1#if android\n\1rootPath = "shadowslice/";\n\1#end\n\1\2',
        content
    )

    if count:
        path.write_text(new_content, encoding="utf-8")
        patched += count
        print("Parcheado:", path)

if patched == 0 and already == 0:
    raise RuntimeError(
        "Se encontró ManifestResources.hx, "
        "pero no se reconoció la línea que debemos modificar."
    )

print(f"Shadow Slice configurado. Nuevos parches: {patched}; ya existentes: {already}.")
