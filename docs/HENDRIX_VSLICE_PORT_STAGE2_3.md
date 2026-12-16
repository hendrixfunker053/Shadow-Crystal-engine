# Port V-Slice (via P-Slice) -> source/hendrix  (Etapas 2 y 3)

## Etapa 2 - touch de P-Slice reemplazado por el de Shadow Crystal
- hendrix/compatibility/touch/VsliceTouchPad.hx : Back (MobileButton.back), RESET, MODIFIERS, FAVORITE, CHARACTER (TouchButton,
  mismas imagenes mobile/freeplay/*). Expone buttonA/B/C/X/Y/F/Up/Down.justPressed/pressed como el touchPad de P-Slice.
  slideIn/slideOut/fadeIn/fadeOut/shake/setEnabled reemplazan los tweens de alpha y forEachAlive.
- hendrix/compatibility/touch/{TouchUtil,SwipeUtil,TouchZone}.hx : shims (FlxG.touches + mouse, TouchInput.justSwiped).
- FreeplayState: touchPad propio en su camara; arrastre vertical cambia seleccion (100px), tocar capsula = seleccionar/confirmar,
  tocar al DJ = Character Select. (reemplaza TouchZone + ScrollableObject de Psych mobile)
- CapsuleOptionsMenu: tocar el panel (fuera de flechas) confirma la instrumental.
- CharSelectSubState: boton Back de SC; TouchZone de la rejilla via shim.
- Backend: Highscore.songFCState, ResetScoreSubState(onScoreReset), PlayState.altInstrumentals (usado al cargar el Inst),
  hendrix.vslice.results.Tallies, hendrix.vslice.components.crash.UserErrorSubstate (version simple).

## Etapa 3 - integracion
- MainMenuState 'freeplay': flicker del menu -> openSubState(new hendrix.vslice.freeplay.FreeplayState()) (transicion propia de V-Slice).
  Se retiro el wipe improvisado anterior. Si un mod sobreescribe FreeplayState (script) se respeta como antes.
- Salidas: PlayState / PauseSubState -> StickerSubState -> FreeplayState.build(); QuickPanel y fallback del main menu -> FreeplayState.build().
- hendrix FreeplayState y StickerSubState usan states.MainMenuState.
- states/FreeplayState.hx y substates/vslice/VSliceCharSelectSubState.hx quedan SIN uso desde los menus
  (se dejan porque MusicPlayer/StoryWeeks/PauseSubState usan sus miembros estaticos); se pueden borrar despues.

NO COMPILADO. Esperando errores del primer build.
