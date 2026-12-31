#!/usr/bin/env python3
"""Hace que Shadow Slice busque sus assets en assets/shadowslice/."""

import glob
import re

done = 0
paths = set()

# ManifestResources siempre puede contener la asignación.
paths.update(glob.glob(".haxelib/**/ManifestResources.hx", recursive=True))

# Buscar en todas las fuentes Haxe instaladas o generadas.
for path in glob.glob("**/*.hx", recursive=True):
    try:
        with open(path, "r", encoding="utf-8") as f:
            text = f.read()
    except (OSError, UnicodeDecodeError):
        continue

    if "defaultRootPath" in text:
        paths.add(path)

# Acepta Assets o lime.utils.Assets y espacios en la asignación.
pattern = re.compile(
    r"(?m)^([ \t]*)(?:(?:lime\.utils\.)?Assets\.defaultRootPath"
    r"[ \t]*=[ \t]*)[^;\r\n]+;",
)

replacement = r'\1Assets.defaultRootPath = "assets/shadowslice/";'

for path in sorted(paths):
    try:
        with open(path, "r", encoding="utf-8") as f:
            text = f.read()
    except (OSError, UnicodeDecodeError):
        continue

    new_text, replacements = pattern.subn(replacement, text)

    if replacements:
        with open(path, "w", encoding="utf-8") as f:
            f.write(new_text)
        done += replacements
        print(f"{path}: {replacements} asignación(es) reemplazada(s)")

print(f"shadowslice rootpath: {done} archivos editados")

if done == 0:
    raise AssertionError(
        "no se encontró ninguna asignación de Assets.defaultRootPath "
        "compatible"
    )
