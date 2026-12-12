# Camera Editor + V-Slice chart editor extras

Nuevos archivos:
- source/states/editors/CameraEditorState.hx
- source/states/editors/content/CameraEditorData.hx   (eventos + exportador/importador Lua)
- source/states/editors/content/ChartingExtras.hx     (extras V-Slice del chart editor)

Cambios minimos (solo aditivos) en:
- MasterEditorMenu.hx  -> entrada "Camera Editor"
- ChartingState.hx     -> campo `extras`, `new ChartingExtras(this)` al final de create(), `extras.update()` en update(), lineas de ayuda F1

Export: data/<cancion>/camera_events.lua (carpeta del chart que se edita; si no se puede deducir, mods/<mod>/data/<cancion>/).
El Lua lleva el JSON de los eventos en un comentario, asi que el editor puede reabrirlo.

AVISO: no se pudo compilar en el entorno donde se escribio. Si Haxe da errores, mandalos para corregirlos.

## v2
- Camera Editor: stages del juego base (StageWeek1, Spooky, Philly, Limo, Mall, School, Tank, PhillyStreets...) se construyen dentro del editor
  usando el mismo switch que PlayState (el editor expone stages/variables/camGame/... que BaseStage espera). Los stages JSON/de mods se cargan igual que antes.
- Controles tactiles: pellizco = zoom de la linea de tiempo / vista libre, dos dedos = desplazar, arrastrar con un dedo en zona vacia = desplazar timeline,
  toque = mover cabezal, asa grande en el cabezal, botones Undo/Redo/Dup/Del, modo Multi (multiseleccion sin teclado), filas y asas de redimensionar mas grandes en movil.

## v3 (chart editor, estilo V-Slice sobre la estetica Psych)
- Playbar inferior: |< Play >| , tiempo/compas, velocidad (-/+/reset), mute Inst/Voc, snap < 1/16 >, zoom Z-/Z+
- Arrastrar la cola de un sustain (asa blanca) para alargar/acortar, cuantizado al snap actual
- Ctrl + rueda = cambiar snap
- Tactil: dos dedos arriba/abajo = desplazar la cancion, pellizco = zoom del grid (si el primer dedo puso una nota por error, se deshace)
- Cambios en ChartingState.hx (solo guardas): Ctrl+rueda ya no scrollea; el zoom tambien acepta peticiones de extras.zoomDir
