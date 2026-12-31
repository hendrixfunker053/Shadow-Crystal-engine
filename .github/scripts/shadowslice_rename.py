#!/usr/bin/env python3
"""Mueve las clases Java de Shadow Slice (Lime, extensiones y SDL) a paquetes
propios para que no choquen con las de Shadow Crystal. Se corre en vslice_engine/."""
import os, re, shutil

RULES = [
    (re.compile(r'org([./_])haxe([./_])(lime|extension|HXCPP)'), r'org\1haxe\1vslice\2\3'),
    (re.compile(r'org([./_])libsdl([./_])app'), r'org\1libsdl\1vslice\2app'),
    (re.compile(r'package org\.haxe;'), 'package org.haxe.vslice;'),
]
EXT = ('.java', '.kt', '.cpp', '.c', '.h', '.mm', '.hx', '.hxp', '.xml', '.gradle', '.pro')
SKIP = {'.git', 'assets', 'art', 'export'}

changed, files = 0, []
for root, dirs, names in os.walk('.'):
    dirs[:] = [d for d in dirs if d not in SKIP]
    files += [os.path.join(root, n) for n in names]

for path in files:
    if not path.endswith(EXT):
        continue
    with open(path, 'rb') as f:
        old = f.read().decode('latin-1')  # conserva los bytes tal cual
    new = old
    for rx, to in RULES:
        new = rx.sub(to, new)
    if new != old:
        with open(path, 'wb') as f:
            f.write(new.encode('latin-1'))
        changed += 1

moved = 0
for path in files:
    new = re.sub(r'/org/haxe/(lime/|extension/|HXCPP\.java)', r'/org/haxe/vslice/\1', path)
    new = new.replace('/org/libsdl/app/', '/org/libsdl/vslice/app/')
    if new != path:
        os.makedirs(os.path.dirname(new), exist_ok=True)
        shutil.move(path, new)
        moved += 1

print(f'shadowslice: {changed} archivos editados, {moved} movidos')
assert changed and moved, 'no se encontro nada que renombrar'
