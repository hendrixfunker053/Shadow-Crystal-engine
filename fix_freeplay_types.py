from pathlib import Path
import sys

file = Path("source/states/FreeplayState.hx")

if not file.exists():
    sys.exit("ERROR: No se encontró FreeplayState.hx")

source = file.read_text()
changes = {
    "insert(Math.max(0, capsuleLayer), vSliceCapsules);":
    "insert(Std.int(Math.max(0, capsuleLayer)), vSliceCapsules);",

    "var colorIndex:Int = i == curSelected ? 0 : Math.min(1, activeStyle.capsuleTextColors.length - 1);":
    "var colorIndex:Int = i == curSelected ? 0 : Std.int(Math.min(1, activeStyle.capsuleTextColors.length - 1));"
}

for old, new in changes.items():
    count = source.count(old)

    if count == 0:
        if new in source:
            print(f"YA CORREGIDO: {old[:45]}")
            continue
        sys.exit(f"ERROR: No se encontró el código esperado:\n{old}")

    if count != 1:
        sys.exit(f"ERROR: Coincidencias inesperadas: {count}")

    source = source.replace(old, new)
    print(f"CORREGIDO: {old[:45]}")

file.write_text(source)
print("\nFreeplayState.hx actualizado correctamente.")
