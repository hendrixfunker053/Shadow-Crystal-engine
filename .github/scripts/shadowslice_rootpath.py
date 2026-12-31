#!/usr/bin/env python3
"""Hace que Shadow Slice busque sus assets en assets/shadowslice/."""
import glob
import re

done = 0
paths = set(glob.glob(".haxelib/**/ManifestResources.hx", recursive=True))

# Buscar también cualquier archivo Haxe que use defaultRootPath.
for path in glob.glob(".haxelib/**/*", recursive=True):
    if path.lower().endswith(".hx"):
        try:
            with open(path, "r", encoding="utf-8") as f:
                text = f.read()
        except (OSError, UnicodeDecodeError):
            continue

        if "defaultRootPath" in text:
            paths.add(path)

pattern = re.compile(
    r'^([ \t]*)(Assets\.defaultRootPath\s*=\s*rootPath\s*;)',
    re.MULTILINE,
)

for path in sorted(paths):
    try:
        with open(path, "r", encoding="utf-8") as f:
            text = f.read()
    except (OSError, UnicodeDecodeError):
        continue

    replacement = r'\1Assets.defaultRootPath = "assets/shadowslice/";'
    new_text = pattern.sub(replacement, text)

    if new_text != text:
        with open(path, "w", encoding="utf-8") as f:
            f.write(new_text)
        done += 1

print(f"shadowslice rootpath: {done} archivos editados")
assert done, "no se encontró ninguna asignación defaultRootPath"
