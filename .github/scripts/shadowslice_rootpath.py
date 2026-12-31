#!/usr/bin/env python3
"""Hace que Shadow Slice busque sus assets en assets/shadowslice/."""
import glob, re
done = 0
for path in glob.glob('.haxelib/**/ManifestResources.hx', recursive=True):
    s = open(path, encoding='utf-8').read()
    new, n = re.subn(r'^([ \t]*)(Assets\.defaultRootPath\s*=\s*rootPath;)',
                     r'\1#if android\n\1rootPath = "shadowslice/";\n\1#end\n\1\2', s, flags=re.M)
    if n:
        open(path, 'w', encoding='utf-8').write(new)
        print('parchado', path)
        done += 1
assert done, 'no se encontro la plantilla ManifestResources.hx'
