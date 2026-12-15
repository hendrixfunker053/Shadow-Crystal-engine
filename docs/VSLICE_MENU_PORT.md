# V-Slice Freeplay and Character Select port

This patch ports the Freeplay presentation and Character Select visuals to the
Psych Engine APIs used by Shadow Crystal Engine. It does not import V-Slice's
registry/state framework into Psych.

## Design

- Psych `FreeplayState` remains responsible for loading week metadata, song
  lists, custom difficulties, chart previews, score/reset actions and the
  custom pause-state information.
- The V-Slice Freeplay art is rendered with Psych/Flixel sprites, Animate
  atlases, Sparrow atlases and groups.
- Character Select is a `MusicBeatSubstate` using Psych `controls`, plus the
  existing mobile `TouchInput` interface.
- The backing cards follow the P-Slice BF/Pico card treatment: moving text
  strips, beat-synced glow, Pico's scrolling backdrops and the confirmation
  animations.
- Only the original Freeplay and Character Select image directories are
  included from `vslice_assets`; the submodule itself is not edited.

## Required submodule

The repository pins `vslice_assets` to
`FunkinCrew/funkin.assets@724eba9de9e76761d9cefd52169926bc51c760a5`.

For a working Git checkout, run:

```sh
git submodule update --init --recursive
```

Or clone the repository with its submodule in one step:

```sh
git clone --recurse-submodules https://github.com/hendrixfunker053/Shadow-Crystal-engine.git
```

Do not copy the entire asset repository into `assets/`. `Project.xml` mounts
only these two folders at build time:

- `vslice_assets/preload/images/freeplay` -> `assets/shared/images/freeplay`
- `vslice_assets/preload/images/charSelect` -> `assets/shared/images/charSelect`

## Controls

- Freeplay: use Psych's normal song/difficulty controls.
- Character Select: press `TAB` or tap the Freeplay DJ; use arrow keys/swipes to
  move and Enter/tap to confirm; Back/Escape returns to Freeplay.
- Base-game Character Select currently exposes the V-Slice base player entries
  represented by this asset pin (Pico at slot 3 and Boyfriend at slot 4).

## Android CI build

The existing `.github/workflows/main.yml` checks out recursive submodules for
Android, iOS and desktop jobs. After committing/pushing the overlay to the
repository, start **Actions -> Build -> Run workflow** (or let a push to
`main` trigger it). Download the `androidBuild` artifact from the successful
workflow run.

## Validation note

The source integration was checked for referenced asset paths, project XML
asset entries and basic Haxe delimiter balance. A local Haxe/Lime toolchain is
not installed in the authoring environment, so no native compilation or APK
verification is claimed here. The GitHub Actions workflow is configured to
perform that real build and report any compiler diagnostics.


## Classic menu switches (Shadow Crystal Options)

Two persisted checkboxes are added to `Shadow Crystal Options`:

- `Old Freeplay Menu`: when enabled, Freeplay uses the classic Psych layout and does not create the V-Slice DJ, capsules or backing card.
- `Old Character Select`: when enabled, the V-Slice Character Select overlay is disabled and the classic Psych behavior (no character-select overlay) is retained. This repository did not contain a separate legacy Character Select state, so this toggle does not pretend to restore one.

Apply `patches/clientprefs-old-menu-options.patch` to `source/backend/ClientPrefs.hx` before building. The new preference fields are saved automatically by Psych's `ClientPrefs` reflection-based save system.
