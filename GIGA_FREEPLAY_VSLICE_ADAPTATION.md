# Shadow Crystal Engine: Giga Freeplay / Character Select adaptation

## Scope of this pass

This pass compares the uploaded V-Slice and Shadow Slice sources against Shadow Crystal's Psych-based implementation. It ports menu behaviour and data contracts selectively instead of copying whole Haxe states whose engine dependencies do not exist in Shadow Crystal.

### Implemented

- V-Slice-style player registry reader under `source/backend/vslice/`.
- Player entries from `registry/players`, Freeplay styles from `registry/ui/freeplay/styles`, album data from `registry/ui/freeplay/albums`, and song metadata from `data/<song>/metadata.json`.
- Registry lookup is mod-aware: current mod, globally enabled mods, then the engine's packaged data. Registry caches are reset when Freeplay is constructed.
- V-Slice player ownership filtering (`showUnownedChars` and `freeplayCharacter`). Existing Psych songs without metadata remain available to Boyfriend-style profiles.
- Character Select roster is built from `charSelect.position`, with collision fallback and built-in BF/Pico entries.
- Character Select and Freeplay prefer V-Slice `freeplay/icons/<character>pixel` art, including XML-backed animated icons, before falling back to existing Psych assets.
- Freeplay styles supply the background, capsule atlas, selector atlas, digital-number atlas, capsule text colours and DJ asset.
- DJ animation names and per-animation offsets are read from the player registry.
- Freeplay uses safe image fallbacks for its backing background/card so a missing optional atlas does not crash the entire menu.
- Each Freeplay style now applies its own `startDelay` after the confirmation animation, matching V-Slice timing for BF/Pico.
- Song metadata drives preview start/end, Erect/Nightmare availability, album art/title/artists, week label, rating and the NEW indicator.
- The previous Character Select `nameTag` initialization-order crash remains fixed.
- Character changes rebuild Freeplay so the character's song ownership filter and style are refreshed together.
- Main Menu → Freeplay uses the V-Slice transition gradient, with a safe fallback if the gradient cannot be loaded.
- Android file extraction and between-song loading share `LoadingScreenVisuals`: the same black background, mic stand, clipped progress fill, randomized runner, and runner JSON scale/offsets. The extraction screen does not add text overlays.
- Camera Editor's one-finger pointer now feeds the same interaction path as mouse input; the existing two-finger pinch/pan path remains available.

## Data added

- `assets/shared/registry/players/bf.json`
- `assets/shared/registry/players/pico.json`
- `assets/shared/registry/ui/freeplay/styles/*.json`
- `assets/shared/registry/ui/freeplay/albums/*.json`
- `assets/shared/data/*/metadata.json` (60 song metadata files)

These are V-Slice data files, not copied V-Slice engine classes.

## Required submodule contents

The uploaded `Shadow-Crystal-engine-main.zip` has an empty `vslice_assets/` directory. The engine source expects the existing `vslice_assets` submodule to be initialized and populated. `Project.xml` now packages the required `freeplay`, `charSelect`, `loading`, `digital_numbers` and `digital_numbers_pico` assets from that submodule. Do not replace those directories with the V-Slice assets folder; the registry/data paths and V-Slice art paths serve different roles.

`FunkinOptions.otf` is resolved through the existing `QuickPanelButton.panelFont()` helper and falls back to `vcr.ttf` when it is absent. The uploaded engine archive did not contain the font binary, so its presence in the user's actual repository must be confirmed before expecting that exact typeface on the loading screen.

## Important limits / verification status

- This is a source integration, not a compiled APK/build. No Haxe compiler was available in the working environment.
- The V-Slice assets submodule was empty in the uploaded archive, so image/atlas names could not be checked against the actual submodule files or tested at runtime.
- `altInstrumentalSongs` is read into the metadata model, but a full V-Slice alternate-instrumental chooser is not yet ported into Psych's Freeplay interaction flow.
- V-Slice's full capsule rendering, score-rank effects, random-song capsule and all of its editor-driven animation states are not wholesale ports. Shadow Crystal keeps its Psych song/chart/highscore pipeline and adds the V-Slice registry-backed presentation/data layer.
- The new/changed Haxe files received structural delimiter checks and all added JSON files were parsed successfully. This is not a substitute for compiling with the real submodule and testing on device.

## Build / test checklist

1. Initialize/update the `vslice_assets` submodule before compiling.
2. Confirm `FunkinOptions.otf` exists under the compiled `assets/fonts` path if that font is required rather than the VCR fallback.
3. Build the Android/desktop target.
4. Test BF and Pico profiles, then a third-party player registry entry with its own `freeplayStyle`, `freeplayDJ`, `charSelect.position` and icon.
5. Test one song with no metadata, one with an album, one with `allowErectVariants`, one with `allowNewTag`, and one owned by Pico.
6. Test returning from Character Select after changing players; verify the list, icon, background, DJ and album all refresh.
7. Test Main Menu → Freeplay, Android extraction screen, between-song loading screen, and Camera Editor pointer / two-finger gestures on the target phone.
