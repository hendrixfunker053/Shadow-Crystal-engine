# Shadow Crystal Engine: Freeplay / Character Select integration notes

## Applied fix
`source/substates/vslice/VSliceCharSelectSubState.hx`

- Moved the initial `loadSelectedCharacter(false)` call until after `nameTag` is constructed and added to the state.
- Added a null guard around the name-tag graphic update.
- This fixes the startup ordering bug responsible for the reported `Null Object Reference` at line 267.

## Source review findings

- The engine's current `states.FreeplayState` is a Psych Freeplay implementation with a V-Slice presentation layer added around it. It is not the V-Slice Freeplay architecture.
- V-Slice's full Freeplay implementation lives in `mikolka.vslice.freeplay.FreeplayState` and depends on V-Slice-specific classes (FreeplayHelpers, FreeplaySongData, PlayerRegistry, FreeplayStyleRegistry, custom camera/path/substate wrappers, capsule/backcard classes, and mobile scaling helpers). Copying that class directly would not compile in this Psych-based engine.
- V-Slice Character Select likewise depends on its own PlayerRegistry/PlayableCharacter, atlas, camera, controls, mod-selector, and touch-zone abstractions. It needs an adapter layer, not a raw file replacement.
- Shadow Crystal already has a custom `states.FreeplayState`, `VSliceBackingCard`, `VSliceSongCapsule`, and `VSliceCharSelectSubState`. These are the best integration points for a staged port.
- The uploaded engine archive contains an empty `vslice_assets/` submodule directory (only the directory entry is present). The asset repository itself was therefore not available for validating exact asset filenames or rebuilding atlases from this archive.

## Not yet implemented / requires integration work
- V-Slice registry + metadata adapter and data-driven Freeplay population.
- V-Slice capsule/backcard/difficulty/album presentation and selection behavior.
- Full V-Slice Character Select roster, registry-driven unlocks and character metadata.
- Main Menu -> Freeplay transition choreography.
- Asset path audit and image-layer correction against the actual `vslice_assets` checkout.
- Camera Editor mobile timeline/track controls redesigned around a conventional video-editor interaction model.
- File-loading screen skin matching the song-transition loading screen using compiled Funkin' Options assets.

## Validation
This archive contains the source-level null-reference fix only. It has not been compiled. A full implementation cannot be honestly marked complete without the actual `vslice_assets` submodule contents and a build/test pass.
