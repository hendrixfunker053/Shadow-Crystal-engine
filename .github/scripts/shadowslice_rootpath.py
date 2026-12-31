#!/usr/bin/env python3
"""Hace que Shadow Slice busque sus assets en assets/shadowslice/."""
import glob
import re

done = 0
paths = set(glob.glob('.haxelib/**/ManifestResources.hx', recursive=True))

# Buscar también archivos con otra capitalización o ubicación.
for path in glob.glob('.haxelib/**/*', recursive=True):
    if path.lower().endswith('.hx'):
        try:
            text = open(path, encoding='utf-8').read()
        except (OSError, UnicodeDecodeError):
            continue
        if 'defaultRootPath' in text:
            paths.add(path)

for path in sorted(paths):
    with open(path, encoding='utf-8') as f:
        text = f.read()

    pattern = re.compile(
        r'^([ \t]*)(Assets\.defaultRootPath\s*=\s*rootPath\s*;)',
        re.MULTILINE,
    )
    new
