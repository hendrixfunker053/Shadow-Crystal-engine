# Port V-Slice (via P-Slice) -> source/hendrix  (Etapa 1)

Paquetes `mikolka.*` renombrados a `hendrix.*`:
- hendrix.funkin.*            (AtlasText, FlxAtlasSprite, FunkinSound, players, freeplay styles/albums, Scoring, utils...)
- hendrix.compatibility.*     (ModsHelper, VsliceOptions, FunkinPath/Controls/Camera, FreeplayHelpers, FreeplaySongData)
- hendrix.vslice.freeplay.*   (Freeplay completo: capsulas, backcards, DJ, albumes, letras...)
- hendrix.vslice.charSelect.* (Character Select completo)
- hendrix.vslice.StickerSubState, hendrix.vslice.ui.obj.ModSelector

Adaptaciones hechas:
- MobileScaleMode: reemplazado por un shim que lee FlxG.width (WideScreen de SC).
- CacheSystem -> backend.Paths (currentTrackedAssets / clearStoredMemory / clearUnusedMemory).
- Haptics: stub local (no hace falta extension-haptics).
- ClientPrefs: favSongIds, lastFreeplayMod, loggingType, strictLoadingScreen, vibrating, vsliceForceNewTag,
  vsliceFreeplayColors, vsliceLegacyBar, vsliceNaughtyness, vsliceSpecialCards; keybinds char_select/favorite/bar_left/bar_right.
- Controls: CHAR_SELECT, FAVORITE, BAR_LEFT, BAR_RIGHT, SCREENSHOT(false), isInSubstate, mobileC.
- shaders: AngleMask, BlueFade, GaussianBlurShader, Grayscale, HSVShader, LeftMaskShader, MosaicEffect, PureColor, StrokeShader (copiados de P-Slice si faltaban).

PENDIENTE (etapa 2): reemplazar todo `touchPad` / `TouchUtil` / `addTouchPad` / `TouchButton` de P-Slice por TouchInput de SC
(FreeplayState, CharSelectSubState, CapsuleOptionsMenu, ModArrows, PicoCard, AlbumRoll, CustomAnimControl, FreeplayFlames, LetterSort).
PENDIENTE (etapa 3): enganchar MainMenu -> Freeplay (transiciones V-Slice) y quitar states.FreeplayState / VSliceCharSelectSubState viejos.
NO COMPILADO.
