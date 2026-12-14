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

## v4 (Android / wide)
- Se quitaron los gestos propios (chocaban con mobile.EditorPad). Ahora los dos editores usan el sistema tactil de SC:
  dos dedos = rueda del mouse, boton PAN = clic derecho (paneo / menu contextual), CTRL/SHIFT sticky en el pad.
- Camera Editor: en movil el timeline sube y deja libre la zona de los botones del pad; arrastrar un dedo en zona vacia desplaza la linea, un toque mueve el cabezal.
- Chart editor: la playbar va arriba en movil (abajo esta el pad); el boton Commands queda a su derecha.
- Wide: el panel del Camera Editor se ancla al borde derecho (FlxG.width - 370) y la vista del stage ocupa el resto; la playbar del chart editor respeta WideScreen.offset.

## v5 (Camera Editor estilo editor de video)
- Layout nuevo: barra izquierda (Back/Undo/Redo/Fit/Menu), vista previa al centro, rueda de herramientas a la derecha
  (Focus / Zoom / Bop / Layers + Auto = generar desde secciones), fila Song / Save / Play, timeline abajo con CABEZAL FIJO
  (la linea se desliza; burbuja de tiempo actual con el color de acento y burbuja blanca con la duracion total).
- El panel de propiedades aparece al seleccionar un evento (o con Layers / Song) y se cierra con "x".
- Chips de seleccion sobre la vista previa: Delete, Duplicate, Go to, Multi.
- Tira de controles del timeline: snap, zoom +/-, saltar al evento anterior/siguiente.
- Tactil sin EditorPad: arrastrar = mover el tiempo, pellizco = zoom, dos dedos = mover tiempo / vista; boton Atras de Android = salir.
- Temas: Freeplay (por defecto), Default, Light, Dark, V-Slice y Custom (fondo, filas y COLOR DE ACENTO editables).
- Wide: todo el layout se calcula con FlxG.width / FlxG.height (computeLayout).

## v6 (rueda de herramientas segun la mockup)
- Rueda negra con cruz blanca y 4 sectores (fuente y ruta de iconos del quick-panel):
  charts (arriba) -> Chart Editor | camera editor options (derecha) -> panel Song/Layers/Event | back (abajo) -> salir | cam events (izquierda) -> sub-rueda: focus / zoom / bop / back. Centro: Auto (genera Focus desde las secciones).
- Iconos nuevos en assets/shared/images/quick-panel/icons/: camera-editor-charts, camera-editor-camera, camera-editor-options, camera-editor-back
  (si ya tienes engranajes/back en el quick-panel, cambia las constantes ICON_* al inicio de CameraEditorState.hx).

## v7 (menus, estilo, tactil)
- Menus File/Edit/View: botones de 290px y alto tactil (34 en movil), sin textos montados; el area de la caja cubre todo el menu.
- Fuente FunkinOptions (la del quick-panel) en todo el editor (excepto los campos de texto de Psych-UI).
- Nueva pestana "Style": alto de filas (compacto/normal/grande), color por tipo de evento, color y mute por capa
  (las capas silenciadas NO se exportan al Lua), nombres de capa/grid on-off, fondo: Default / Checker (cuadros en movimiento) / Image (importada).
  View > "Style / Background..." abre la pestana.
- Tactil: doble toque en una fila vacia = crea un evento del tipo de esa capa; pulsacion larga sobre un evento = multiseleccion;
  toque corto con dos dedos = deshacer.

## v8 (chart editor: visual original + funciones V-Slice)
- Se apagaron los extras visuales del chart editor (VISUAL_EXTRAS=false en ChartingExtras.hx): sin playbar, minimapa, numeros de compas, boton Commands ni pestana Tools.
- Se mantienen las FUNCIONES: paleta de comandos (Ctrl+P), menu contextual, flip/mirror/align/invert, Ctrl+rueda = snap, arrastrar la cola de un sustain.
- Nuevo (V-Slice): ventanas movibles "Player Preview" / "Opponent Preview" (View > ... o paleta de comandos) que muestran al personaje de la cancion
  cantando las notas de su lado (con sustains) y haciendo idle en el beat.

## v9
- Botones tactiles del Camera Editor con margen de toque extra (18 px en movil) y seleccion del boton mas cercano al toque.
