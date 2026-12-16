# shadow-crystal-fixes4 — cambios

Copia estos archivos encima del source (misma ruta). Nada se pudo compilar aqui (sin Haxe), revisa el primer build.

## Crash de Freeplay
- NUEVO source/shaders/ShaderSource.hx: carga el .frag y, si no existe (hsv, grayscale, gaussianBlur, mosaic), usa una copia embebida.
- shaders/HSVShader.hx, Grayscale.hx, GaussianBlurShader.hx, MosaicEffect.hx: usan ShaderSource.
- hendrix/vslice/freeplay/capsule/SongMenuItem.hx: cada shader se crea en su propio try/catch.
- hendrix/vslice/freeplay/FreeplayState.hx: update()/lerpScoreDisplays() ya no revientan si create() fallo a medias (el 2.o "Null Object Reference").

## Pantalla de carga de archivos
- objects/loading/LoadingScreenVisuals.hx: BF/GF se escalan para que todo su recorrido quepa sobre el stand (ya no flotan arriba); modo indeterminado (franja animada) cuando aun no hay total.
- mobile/CopyState.hx: sin "0 / 0" (muestra "PREPARING GAME FILES..." + segundos), porcentaje, archivo actual abreviado, fase de verificacion con contador propio, JNI cacheado (subian los FPS), y si el copiador nativo falla sigue en vez de colgarse.

## Camera Editor (states/editors/CameraEditorState.hx)
- La "X" del panel nunca respondia (el panel se comia el toque): arreglado.
- Arrastrar con un dedo en zona vacia del stage mueve la vista libre.
- Toque con tres dedos = Redo (dos dedos = Undo, como antes).

## Open mod folder
- states/ModsMenuState.hx: abre siempre la carpeta mods del Storage Type activo (Data/Media/Obb/External).
- backend/CoolUtil.hx: openFolder en movil usa DataFolder (antes lanzaba explorer.exe).
- project/.../DataFolder.java: respaldo con el proveedor del sistema para Media/External.
