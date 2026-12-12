package states.editors.content;

import flixel.FlxBasic;
import flixel.util.FlxDestroyUtil;

import flixel.input.touch.FlxTouch;
import openfl.display.BitmapData;
import flash.geom.Rectangle;

import states.editors.ChartingState;
import states.editors.ChartingState.UndoAction;
import states.editors.content.MetaNote;
import states.editors.content.Prompt;

typedef PaletteCommand =
{
	var name:String;
	var desc:String;
	var key:String;
	var run:Void->Void;
}

/**
 * Funciones del chart editor de V-Slice portadas a Psych-UI, sin modificar el comportamiento del chart editor de Shadow Crystal:
 *  - Paleta de comandos (Ctrl+P / boton "Commands")
 *  - Menu contextual (clic derecho sin arrastrar, o mantener pulsado en movil)
 *  - Flip / Mirror / Alinear a la cuadricula / Quitar notas apiladas / mover y alargar con teclado
 *  - Seleccion avanzada (invertir, arriba/abajo del cursor...)
 *  - Minimapa de notas con cursor (note preview) y numeros de compas
 *  - Pestana "Tools" en el menu superior y acceso al Camera Editor
 */
@:access(states.editors.ChartingState)
class ChartingExtras
{
	#if mobile
	static inline var UI_H:Int = 34;
	static inline var MINI_W:Int = 40;
	#else
	static inline var UI_H:Int = 22;
	static inline var MINI_W:Int = 26;
	#end

	var s:ChartingState;
	var commands:Array<PaletteCommand> = [];

	// menu contextual
	var menuGroup:FlxSpriteGroup;
	var menuButtons:Array<PsychUIButton> = [];
	var menuOpen:Bool = false;
	var rcStart:FlxPoint = FlxPoint.get();
	var holdTime:Float = 0;
	var holdStart:FlxPoint = FlxPoint.get();

	// minimapa
	var miniBg:FlxSprite;
	var miniNotes:FlxSprite;
	var miniHead:FlxSprite;
	var miniH:Int = 400;
	var miniLastCount:Int = -1;
	var miniTimer:Float = 0;
	var miniDragging:Bool = false;

	// compases
	var measureTexts:Array<FlxText> = [];
	var measureKey:String = '';

	// playbar
	var barBg:FlxSprite;
	var playBtn:PsychUIButton;
	var timeTxt:FlxText;
	var rateBtn:PsychUIButton;
	var snapBtn:PsychUIButton;
	var instBtn:PsychUIButton;
	var vocBtn:PsychUIButton;
	var lastInstVol:Float = 0.6;
	var lastVocVol:Float = 1;

	// sustain (arrastrar la cola) y gestos tactiles
	var tailHandle:FlxSprite;
	var tailNote:MetaNote = null;
	var tailDragging:Bool = false;
	var pinchActive:Bool = false;
	var pinchDist:Float = 0;
	var pinchMidY:Float = 0;
	var pinchAccum:Float = 1;
	var pressTime:Float = 0;
	var pressUndoCount:Int = 0;
	public var zoomDir:Int = 0; // lo lee ChartingState (-1 = Z, 1 = X)
	var pendingZoom:Int = 0;

	// paleta
	var paletteInput:PsychUIInputText;
	var paletteRows:Array<FlxText> = [];
	var paletteRowBgs:Array<FlxSprite> = [];
	var paletteFiltered:Array<PaletteCommand> = [];
	var paletteSel:Int = 0;
	var paletteScroll:Int = 0;
	static inline var PALETTE_ROWS:Int = 8;

	public function new(state:ChartingState)
	{
		s = state;
		buildCommands();
		createMinimap();
		createMeasureLabels();
		createMenuGroup();
		createCommandsButton();
		addToolsTab();
		createPlaybar();
		createTailHandle();
	}

	// ============================================================ COMMANDS
	function cmd(name:String, desc:String, key:String, run:Void->Void)
		commands.push({name: name, desc: desc, key: key, run: run});

	function buildCommands()
	{
		cmd('Undo', 'Undo the last chart editor action.', 'Ctrl+Z', s.undo);
		cmd('Redo', 'Redo the last undone action.', 'Ctrl+Y', s.redo);
		cmd('Save Chart', 'Save the chart (quicksave).', 'Ctrl+S', function() s.saveChart());
		cmd('Playtest Song', 'Start the song from the chart.', 'Enter', s.goToPlayState);
		cmd('Play or Pause Song', 'Toggle chart audio playback.', 'Space', function() s.setSongPlaying(!FlxG.sound.music.playing));

		cmd('Flip Notes', 'Flip selected notes between the player and opponent sides.', 'Ctrl+F', flipNotes);
		cmd('Mirror Notes Horizontally', 'Mirror the selected notes inside their side (left <-> right).', 'Ctrl+M', mirrorHorizontal);
		cmd('Mirror Notes Vertically', 'Reverse the selected notes in time.', '', mirrorVertical);
		cmd('Mirror Notes Horizontally and Vertically', 'Mirror on both axes.', '', function() { mirrorHorizontal(); mirrorVertical(); });
		cmd('Align Selection to Grid', 'Snap the selected notes to the current quantization.', 'Ctrl+G', alignToGrid);
		cmd('Nudge Selection Earlier', 'Move the selected notes one quant earlier.', 'Alt+Up', function() nudge(-1));
		cmd('Nudge Selection Later', 'Move the selected notes one quant later.', 'Alt+Down', function() nudge(1));
		cmd('Lengthen Sustains', 'Add one step to the selected notes\' sustain.', '', function() changeSustain(1));
		cmd('Shorten Sustains', 'Remove one step from the selected notes\' sustain.', '', function() changeSustain(-1));
		cmd('Remove Stacked Notes', 'Delete notes placed exactly on top of each other.', 'Ctrl+Shift+Delete', function() removeStacked(false));
		cmd('Remove Stacked Notes in Selection', 'Same, but only inside the selection.', '', function() removeStacked(true));

		cmd('Select All Notes', 'Select every note in the chart.', '', function() setSelection(allNotes()));
		cmd('Select All Events', 'Select every event in the chart.', '', function() setSelection(allEvents()));
		cmd('Select All Notes and Events', 'Select everything.', '', function() setSelection(allItems()));
		cmd('Invert Selection', 'Select what is not selected and deselect what is.', 'Ctrl+I', invertSelection);
		cmd('Deselect All', 'Clear the selection.', '', function() setSelection([]));
		cmd('Select Items Above Playhead', 'Select everything before the playhead.', 'Shift+Home', function() selectRelative(true));
		cmd('Select Items Below Playhead', 'Select everything after the playhead.', 'Shift+End', function() selectRelative(false));
		cmd('Delete Selection', 'Delete the selected notes and events.', 'Delete', deleteSelection);

		cmd('Go to Start', 'Jump to the beginning of the song.', 'Home', function() seek(0));
		cmd('Go to End', 'Jump to the end of the song.', 'End', function() seek(FlxG.sound.music.length - 1));
		cmd('Go to Next Section', 'Jump to the next section.', '', function() seekSection(1));
		cmd('Go to Previous Section', 'Jump to the previous section.', '', function() seekSection(-1));

		cmd('Open Camera Editor', 'Edit the camera events of this song.', '', openCameraEditor);
	}

	// ============================================================ NOTE HELPERS
	function allNotes():Array<MetaNote>
		return [for (n in s.notes) if(n != null) n];

	function allEvents():Array<MetaNote>
	{
		if(!ChartingState.SHOW_EVENT_COLUMN || s.lockedEvents) return [];
		return [for (e in s.events) if(e != null) cast(e, MetaNote)];
	}

	function allItems():Array<MetaNote>
		return allNotes().concat(allEvents());

	function selectedNoteList():Array<MetaNote>
		return [for (n in s.selectedNotes) if(n != null && !n.isEvent) n];

	function sectionOf(t:Float):Int
	{
		var sec:Int = 0;
		for (i in 0...s.cachedSectionTimes.length)
		{
			if(s.cachedSectionTimes[i] <= t) sec = i;
			else break;
		}
		return Std.int(Math.min(sec, PlayState.SONG.notes.length - 1));
	}

	function setSelection(newSel:Array<MetaNote>)
	{
		var old:Array<MetaNote> = s.selectedNotes;
		s.resetSelectedNotes();
		s.selectedNotes = newSel;
		s.addUndoAction(SELECT_NOTE, {old: old, current: newSel.copy()});
		s.onSelectNote();
		s.forceDataUpdate = true;
	}

	/** Reemplaza las notas seleccionadas por copias modificadas (con undo, igual que mover notas). */
	function mapNotes(label:String, f:Array<Dynamic>->Array<Dynamic>)
	{
		var originals:Array<MetaNote> = selectedNoteList();
		if(originals.length < 1)
		{
			s.showOutput('Select some notes first.', true);
			return;
		}

		var moved:Array<MetaNote> = [];
		for (n in originals)
		{
			s.notes.remove(n);
			var data:Array<Dynamic> = f(n.songData.copy());
			var m:MetaNote = s.createNote(data, sectionOf(data[0]));
			s.notes.push(m);
			moved.push(m);
		}
		s.notes.sort(PlayState.sortByTime);

		var keptEvents:Array<MetaNote> = [for (n in s.selectedNotes) if(n != null && n.isEvent) n];
		s.selectedNotes = moved.copy().concat(keptEvents);
		s.addUndoAction(MOVE_NOTE, {originalNotes: originals, originalEvents: [], movedNotes: moved, movedEvents: []});
		s.softReloadNotes();
		s.onSelectNote();
		s.showOutput('$label: ${moved.length} note(s)');
	}

	function flipNotes()
		mapNotes('Flip', function(d:Array<Dynamic>)
		{
			d[1] = (Std.int(d[1]) + ChartingState.GRID_COLUMNS_PER_PLAYER) % (ChartingState.GRID_COLUMNS_PER_PLAYER * ChartingState.GRID_PLAYERS);
			return d;
		});

	function mirrorHorizontal()
		mapNotes('Mirror', function(d:Array<Dynamic>)
		{
			var cols:Int = ChartingState.GRID_COLUMNS_PER_PLAYER;
			var lane:Int = Std.int(d[1]) % cols;
			var side:Int = Std.int(d[1]) - lane;
			d[1] = side + (cols - 1 - lane);
			return d;
		});

	function mirrorVertical()
	{
		var list:Array<MetaNote> = selectedNoteList();
		if(list.length < 1) { s.showOutput('Select some notes first.', true); return; }
		var minT:Float = Math.POSITIVE_INFINITY;
		var maxT:Float = Math.NEGATIVE_INFINITY;
		for (n in list) { minT = Math.min(minT, n.strumTime); maxT = Math.max(maxT, n.strumTime); }
		mapNotes('Mirror (time)', function(d:Array<Dynamic>)
		{
			d[0] = minT + maxT - d[0];
			return d;
		});
	}

	function alignToGrid()
		mapNotes('Align to grid', function(d:Array<Dynamic>)
		{
			var sec:Int = sectionOf(d[0]);
			var q:Float = s.cachedSectionCrochets[sec] * 4 / s.curQuant;
			var start:Float = s.cachedSectionTimes[sec];
			d[0] = start + Math.round((d[0] - start) / q) * q;
			return d;
		});

	function nudge(dir:Int)
		mapNotes('Nudge', function(d:Array<Dynamic>)
		{
			var sec:Int = sectionOf(d[0]);
			var q:Float = s.cachedSectionCrochets[sec] * 4 / s.curQuant;
			d[0] = Math.max(0, d[0] + dir * q);
			return d;
		});

	function changeSustain(dir:Int)
		mapNotes('Sustain', function(d:Array<Dynamic>)
		{
			var len:Float = (d[2] != null) ? d[2] : 0;
			d[2] = Math.max(0, len + dir * Conductor.stepCrochet);
			return d;
		});

	function removeStacked(onlySelection:Bool)
	{
		var pool:Array<MetaNote> = onlySelection ? selectedNoteList() : allNotes();
		pool.sort(PlayState.sortByTime);
		var seen:Map<String, Bool> = [];
		var removed:Array<MetaNote> = [];
		for (n in pool)
		{
			var key:String = Std.string(Math.round(n.strumTime)) + '_' + Std.string(n.songData[1]);
			if(seen.exists(key)) removed.push(n);
			else seen.set(key, true);
		}

		if(removed.length < 1)
		{
			s.showOutput('No stacked notes found.');
			return;
		}
		for (n in removed)
		{
			s.notes.remove(n);
			s.selectedNotes.remove(n);
		}
		s.addUndoAction(DELETE_NOTE, {notes: removed, events: []});
		s.onSelectNote();
		s.softReloadNotes();
		s.showOutput('Removed ${removed.length} stacked note(s)');
	}

	function invertSelection()
	{
		var current:Array<MetaNote> = s.selectedNotes;
		setSelection([for (n in allItems()) if(!current.contains(n)) n]);
	}

	function selectRelative(above:Bool)
	{
		var t:Float = Conductor.songPosition;
		var sel:Array<MetaNote> = s.selectedNotes.copy();
		for (n in allItems())
			if((above ? n.strumTime <= t : n.strumTime >= t) && !sel.contains(n)) sel.push(n);
		setSelection(sel);
	}

	function deleteSelection()
	{
		if(s.selectedNotes.length < 1) return;
		var removedNotes:Array<MetaNote> = [];
		var removedEvents:Array<EventMetaNote> = [];
		for (n in s.selectedNotes)
		{
			if(n == null) continue;
			if(n.isEvent)
			{
				var ev:EventMetaNote = cast(n, EventMetaNote);
				s.events.remove(ev);
				removedEvents.push(ev);
			}
			else
			{
				s.notes.remove(n);
				removedNotes.push(n);
			}
		}
		s.selectedNotes = [];
		s.onSelectNote();
		s.softReloadNotes();
		s.addUndoAction(DELETE_NOTE, {notes: removedNotes, events: removedEvents});
	}

	function seek(time:Float)
	{
		if(FlxG.sound.music == null) return;
		time = FlxMath.bound(time, 0, Math.max(0, FlxG.sound.music.length - 1));
		s.setSongPlaying(false);
		Conductor.songPosition = time;
		FlxG.sound.music.time = time;
		s.vocals.time = time;
		s.opponentVocals.time = time;
		s.forceDataUpdate = true;
	}

	function seekSection(dir:Int)
	{
		var sec:Int = Std.int(FlxMath.bound(sectionOf(Conductor.songPosition) + dir, 0, s.cachedSectionTimes.length - 1));
		seek(s.cachedSectionTimes[sec]);
	}

	function openCameraEditor()
	{
		s.setSongPlaying(false);
		s.updateChartData();
		FlxG.mouse.visible = false;
		LoadingState.loadAndSwitchState(new CameraEditorState(true), false);
	}

	// ============================================================ UI CREATION
	function createCommandsButton()
	{
		var btn:PsychUIButton = new PsychUIButton(FlxG.width / 2 - 70, 4, 'Commands (Ctrl+P)', openPalette, 140, UI_H);
		btn.cameras = [s.camUI];
		s.add(btn);
	}

	function addToolsTab()
	{
		s.upperBox.addTab('Tools');
		var tab = s.upperBox.getTab('Tools');
		tab.cameras = s.upperBox.cameras;
		var group:FlxSpriteGroup = tab.menu;
		var wid:Int = 230;
		var y:Int = 1;

		function add(label:String, run:Void->Void, ?red:Bool = false)
		{
			var btn:PsychUIButton = new PsychUIButton(0, y, '  ' + label, function()
			{
				s.upperBox.isMinimized = true;
				s.upperBox.bg.visible = false;
				run();
			}, wid, UI_H);
			btn.text.alignment = LEFT;
			if(red)
			{
				btn.normalStyle.bgColor = FlxColor.RED;
				btn.normalStyle.textColor = FlxColor.WHITE;
			}
			group.add(btn);
			y += UI_H + 1;
		}

		add('Command Palette (Ctrl+P)', openPalette);
		add('Flip Notes (Ctrl+F)', flipNotes);
		add('Mirror Notes (Ctrl+M)', mirrorHorizontal);
		add('Align to Grid (Ctrl+G)', alignToGrid);
		add('Invert Selection (Ctrl+I)', invertSelection);
		add('Remove Stacked Notes', function() removeStacked(false));
		add('Open Camera Editor', openCameraEditor);
	}

	function createMinimap()
	{
		miniH = FlxG.height - 160;
		miniBg = new FlxSprite(4, 70).makeGraphic(MINI_W, miniH, 0xAA000000);
		miniBg.scrollFactor.set();
		miniBg.cameras = [s.camUI];
		s.add(miniBg);

		miniNotes = new FlxSprite(4, 70).makeGraphic(MINI_W, miniH, FlxColor.TRANSPARENT, true);
		miniNotes.scrollFactor.set();
		miniNotes.cameras = [s.camUI];
		s.add(miniNotes);

		miniHead = new FlxSprite(2, 70).makeGraphic(MINI_W + 4, 3, FlxColor.WHITE);
		miniHead.scrollFactor.set();
		miniHead.cameras = [s.camUI];
		s.add(miniHead);
	}

	function redrawMinimap()
	{
		var len:Float = (FlxG.sound.music != null) ? FlxG.sound.music.length : 1;
		if(len <= 0) len = 1;

		var bmp:BitmapData = miniNotes.pixels;
		bmp.fillRect(new Rectangle(0, 0, MINI_W, miniH), 0x00000000);

		var laneW:Float = (MINI_W - 2) / (ChartingState.GRID_COLUMNS_PER_PLAYER * ChartingState.GRID_PLAYERS);
		for (n in s.notes)
		{
			if(n == null) continue;
			var y:Int = Std.int(FlxMath.bound(n.strumTime / len * miniH, 0, miniH - 2));
			var lane:Int = Std.int(n.songData[1]);
			var x:Int = 1 + Std.int(lane * laneW);
			var col:FlxColor = (lane < ChartingState.GRID_COLUMNS_PER_PLAYER) ? 0xFF3FB8FF : 0xFFFF5577;
			bmp.fillRect(new Rectangle(x, y, Math.max(1, Math.ceil(laneW)), 2), col);
		}
		if(ChartingState.SHOW_EVENT_COLUMN)
		{
			for (e in s.events)
			{
				if(e == null) continue;
				var y:Int = Std.int(FlxMath.bound(e.strumTime / len * miniH, 0, miniH - 2));
				bmp.fillRect(new Rectangle(0, y, MINI_W, 1), 0xFFFFE04A);
			}
		}
		miniNotes.dirty = true;
		miniLastCount = s.notes.length + s.events.length;
	}

	function createMeasureLabels()
	{
		for (i in 0...3)
		{
			var txt:FlxText = new FlxText(0, 0, 90, '', 14);
			txt.setFormat(null, 14, FlxColor.WHITE, LEFT, OUTLINE_FAST, FlxColor.BLACK);
			txt.scrollFactor.x = 0;
			txt.alpha = 0.75;
			txt.active = false;
			measureTexts.push(txt);
			s.add(txt);
		}
	}

	function updateMeasureLabels()
	{
		if(s.gridBg == null || s.cachedSectionRow == null) return;
		var key:String = s.curSec + '_' + s.curZoom + '_' + s.cachedSectionRow.length;
		if(key == measureKey) return;
		measureKey = key;

		for (i in 0...3)
		{
			var sec:Int = s.curSec - 1 + i;
			var txt:FlxText = measureTexts[i];
			if(sec < 0 || sec >= s.cachedSectionRow.length)
			{
				txt.visible = false;
				continue;
			}
			txt.visible = true;
			txt.text = 'Measure ' + sec;
			txt.x = s.gridBg.x + s.gridBg.width + 6;
			txt.y = s.cachedSectionRow[sec] * ChartingState.GRID_SIZE * s.curZoom + 2;
		}
	}

	// ============================================================ CONTEXT MENU
	function createMenuGroup()
	{
		menuGroup = new FlxSpriteGroup();
		menuGroup.visible = false;
		s.add(menuGroup);
	}

	function closeMenu()
	{
		for (b in menuButtons) menuGroup.remove(b, true);
		for (b in menuButtons) b.destroy();
		menuButtons = [];
		menuGroup.visible = false;
		menuOpen = false;
	}

	function openContextMenu(x:Float, y:Float)
	{
		closeMenu();

		var hasSel:Bool = s.selectedNotes.length > 0;
		var items:Array<{label:String, run:Void->Void}> = [];
		if(hasSel)
		{
			items.push({label: 'Delete', run: deleteSelection});
			items.push({label: 'Flip Notes', run: flipNotes});
			items.push({label: 'Mirror Notes', run: mirrorHorizontal});
			items.push({label: 'Align to Grid', run: alignToGrid});
			items.push({label: 'Lengthen Sustain', run: function() changeSustain(1)});
			items.push({label: 'Shorten Sustain', run: function() changeSustain(-1)});
			items.push({label: 'Deselect All', run: function() setSelection([])});
		}
		items.push({label: 'Invert Selection', run: invertSelection});
		items.push({label: 'Select Above Playhead', run: function() selectRelative(true)});
		items.push({label: 'Select Below Playhead', run: function() selectRelative(false)});
		items.push({label: 'Command Palette...', run: openPalette});

		var wid:Int = 170;
		var hei:Int = UI_H;
		var totalH:Float = items.length * (hei + 1);
		var px:Float = FlxMath.bound(x, 0, FlxG.width - wid);
		var py:Float = FlxMath.bound(y, 0, FlxG.height - totalH);

		for (i in 0...items.length)
		{
			var item = items[i];
			var btn:PsychUIButton = new PsychUIButton(px, py + i * (hei + 1), '  ' + item.label, function()
			{
				closeMenu();
				item.run();
			}, wid, hei);
			btn.text.alignment = LEFT;
			btn.cameras = [s.camUI];
			menuGroup.add(btn);
			menuButtons.push(btn);
		}
		menuGroup.cameras = [s.camUI];
		menuGroup.visible = true;
		menuOpen = true;
		s.ignoreClickForThisFrame = true;
	}

	function mouseOverMenu():Bool
	{
		for (b in menuButtons)
			if(FlxG.mouse.overlaps(b, s.camUI)) return true;
		return false;
	}

	function mouseOverUI():Bool
	{
		if(!s.mainBox.isMinimized && FlxG.mouse.overlaps(s.mainBox.bg, s.camUI)) return true;
		if(!s.infoBox.isMinimized && FlxG.mouse.overlaps(s.infoBox.bg, s.camUI)) return true;
		if(!s.upperBox.isMinimized && FlxG.mouse.overlaps(s.upperBox.bg, s.camUI)) return true;
		if(FlxG.mouse.overlaps(miniBg, s.camUI)) return true;
		return false;
	}

	function selectNoteUnderMouse()
	{
		for (n in s.curRenderedNotes.members)
		{
			if(n != null && n.alive && n.visible && FlxG.mouse.overlaps(n))
			{
				if(!s.selectedNotes.contains(n)) setSelection([n]);
				return;
			}
		}
	}

	// ============================================================ PALETTE
	function openPalette()
	{
		closeMenu();
		ClientPrefs.toggleVolumeKeys(false);
		s.openSubState(new BasePrompt(580, 460, 'Command Palette', buildPalette, updatePalette));
	}

	function fuzzyScore(query:String, text:String):Int
	{
		if(query.length < 1) return 0;
		query = query.toLowerCase();
		text = text.toLowerCase();
		var score:Int = 0;
		var pos:Int = 0;
		var last:Int = -2;
		for (i in 0...query.length)
		{
			var idx:Int = text.indexOf(query.charAt(i), pos);
			if(idx < 0) return -1;
			score += idx - pos;
			if(idx == last + 1) score -= 3;
			last = idx;
			pos = idx + 1;
		}
		return score + text.length;
	}

	function filterPalette(query:String)
	{
		var scored:Array<{c:PaletteCommand, sc:Int}> = [];
		for (c in commands)
		{
			var sc:Int = fuzzyScore(query, c.name);
			if(sc >= 0) scored.push({c: c, sc: sc});
		}
		scored.sort(function(a, b) return a.sc - b.sc);
		paletteFiltered = [for (e in scored) e.c];
		paletteSel = 0;
		paletteScroll = 0;
		refreshPalette();
	}

	function refreshPalette()
	{
		for (i in 0...PALETTE_ROWS)
		{
			var idx:Int = paletteScroll + i;
			var has:Bool = idx < paletteFiltered.length;
			paletteRows[i].visible = has;
			paletteRowBgs[i].visible = has;
			if(!has) continue;

			var c:PaletteCommand = paletteFiltered[idx];
			paletteRows[i].text = c.name + (c.key.length > 0 ? '   [${c.key}]' : '');
			paletteRowBgs[i].color = (idx == paletteSel) ? 0xFF3D8BFF : 0xFF2A2A2A;
		}
	}

	function buildPalette(state:BasePrompt)
	{
		var close:PsychUIButton = new PsychUIButton(state.bg.x + state.bg.width - 40, state.bg.y, 'X', state.close, 40);
		close.cameras = state.cameras;
		state.add(close);

		paletteInput = new PsychUIInputText(state.bg.x + 20, state.bg.y + 62, Std.int(state.bg.width - 40), '', 10);
		paletteInput.cameras = state.cameras;
		paletteInput.onChange = function(old:String, cur:String) filterPalette(cur);
		state.add(paletteInput);

		paletteRows = [];
		paletteRowBgs = [];
		var rowH:Int = UI_H + 6;
		for (i in 0...PALETTE_ROWS)
		{
			var bg:FlxSprite = new FlxSprite(state.bg.x + 20, state.bg.y + 95 + i * (rowH + 2)).makeGraphic(1, 1, FlxColor.WHITE);
			bg.scale.set(state.bg.width - 40, rowH);
			bg.updateHitbox();
			bg.x = state.bg.x + 20;
			bg.y = state.bg.y + 95 + i * (rowH + 2);
			bg.cameras = state.cameras;
			state.add(bg);
			paletteRowBgs.push(bg);

			var txt:FlxText = new FlxText(bg.x + 8, bg.y + (rowH - 16) / 2, bg.width - 16, '', 14);
			txt.cameras = state.cameras;
			state.add(txt);
			paletteRows.push(txt);
		}

		filterPalette('');
		PsychUIInputText.focusOn = paletteInput;
	}

	function runPaletteCommand(idx:Int, state:BasePrompt)
	{
		if(idx < 0 || idx >= paletteFiltered.length) return;
		var c:PaletteCommand = paletteFiltered[idx];
		state.close();
		c.run();
	}

	function updatePalette(state:BasePrompt, elapsed:Float)
	{
		if(FlxG.keys.justPressed.DOWN) paletteSel++;
		else if(FlxG.keys.justPressed.UP) paletteSel--;
		else if(FlxG.mouse.wheel != 0) paletteSel -= FlxG.mouse.wheel;
		else if(FlxG.keys.justPressed.ENTER)
		{
			runPaletteCommand(paletteSel, state);
			return;
		}

		if(paletteFiltered.length > 0)
		{
			paletteSel = Std.int(FlxMath.bound(paletteSel, 0, paletteFiltered.length - 1));
			if(paletteSel < paletteScroll) paletteScroll = paletteSel;
			if(paletteSel >= paletteScroll + PALETTE_ROWS) paletteScroll = paletteSel - PALETTE_ROWS + 1;
			refreshPalette();
		}

		if(FlxG.mouse.justPressed)
		{
			for (i in 0...PALETTE_ROWS)
			{
				if(paletteRowBgs[i].visible && FlxG.mouse.overlaps(paletteRowBgs[i], state.cameras[0]))
				{
					var idx:Int = paletteScroll + i;
					if(idx == paletteSel) runPaletteCommand(idx, state);
					else
					{
						paletteSel = idx;
						refreshPalette();
					}
					return;
				}
			}
		}
	}

	// ============================================================ PLAYBAR (estilo V-Slice)
	function barButton(x:Float, y:Float, label:String, w:Int, cb:Void->Void):PsychUIButton
	{
		var b:PsychUIButton = new PsychUIButton(x, y, label, cb, w, UI_H);
		b.cameras = [s.camUI];
		s.add(b);
		return b;
	}

	function changeQuantBy(dir:Int)
	{
		var idx:Int = Std.int(FlxMath.bound(s.quantizations.indexOf(s.curQuant) + dir, 0, s.quantizations.length - 1));
		s.curQuant = s.quantizations[idx];
		s.forceDataUpdate = true;
	}

	function changeRate(delta:Float)
	{
		var v:Float = FlxMath.bound(FlxMath.roundDecimal(s.playbackRate + delta, 2), s.playbackSlider.min, s.playbackSlider.max);
		s.playbackRate = v;
		s.playbackSlider.value = v;
		s.setPitch(v);
	}

	function createPlaybar()
	{
		var h:Int = UI_H + 8;
		var y:Float = FlxG.height - h + 4;
		var x:Float = 50;

		barBg = new FlxSprite(40, FlxG.height - h).makeGraphic(1, 1, 0xFF000000);
		barBg.scale.set(790, h);
		barBg.updateHitbox();
		barBg.x = 40;
		barBg.y = FlxG.height - h;
		barBg.alpha = 0.65;
		barBg.scrollFactor.set();
		barBg.cameras = [s.camUI];
		s.add(barBg);

		barButton(x, y, '|<', 34, function() seekSection(-1)); x += 36;
		playBtn = barButton(x, y, 'Play', 64, function() s.setSongPlaying(!FlxG.sound.music.playing)); x += 68;
		barButton(x, y, '>|', 34, function() seekSection(1)); x += 40;

		timeTxt = new FlxText(x, y + (UI_H - 16) / 2, 190, '', 14);
		timeTxt.setFormat(null, 14, FlxColor.WHITE, LEFT, OUTLINE_FAST, FlxColor.BLACK);
		timeTxt.scrollFactor.set();
		timeTxt.cameras = [s.camUI];
		s.add(timeTxt);
		x += 196;

		barButton(x, y, '-', 28, function() changeRate(-0.25)); x += 30;
		rateBtn = barButton(x, y, 'x1.00', 56, function() changeRate(1 - s.playbackRate)); x += 58;
		barButton(x, y, '+', 28, function() changeRate(0.25)); x += 36;

		instBtn = barButton(x, y, 'Inst', 48, function()
		{
			if(s.instVolumeStepper.value > 0) { lastInstVol = s.instVolumeStepper.value; s.instVolumeStepper.value = 0; }
			else s.instVolumeStepper.value = lastInstVol;
			s.updateAudioVolume();
		}); x += 50;
		vocBtn = barButton(x, y, 'Voc', 44, function()
		{
			if(s.playerVolumeStepper.value > 0 || s.opponentVolumeStepper.value > 0)
			{
				lastVocVol = Math.max(s.playerVolumeStepper.value, 0.1);
				s.playerVolumeStepper.value = 0;
				s.opponentVolumeStepper.value = 0;
			}
			else s.playerVolumeStepper.value = s.opponentVolumeStepper.value = lastVocVol;
			s.updateAudioVolume();
		}); x += 52;

		barButton(x, y, '<', 26, function() changeQuantBy(-1)); x += 28;
		snapBtn = barButton(x, y, '1/16', 54, function() {}); x += 56;
		barButton(x, y, '>', 26, function() changeQuantBy(1)); x += 34;

		barButton(x, y, 'Z-', 30, function() pendingZoom = -1); x += 32;
		barButton(x, y, 'Z+', 30, function() pendingZoom = 1);
	}

	function updatePlaybar()
	{
		var playing:Bool = (FlxG.sound.music != null && FlxG.sound.music.playing);
		playBtn.text.text = playing ? 'Pause' : 'Play';
		rateBtn.text.text = 'x' + Std.string(FlxMath.roundDecimal(s.playbackRate, 2));
		snapBtn.text.text = '1/' + s.curQuant;
		instBtn.text.text = (s.instVolumeStepper.value > 0) ? 'Inst' : 'Inst X';
		vocBtn.text.text = (s.playerVolumeStepper.value > 0 || s.opponentVolumeStepper.value > 0) ? 'Voc' : 'Voc X';

		var len:Float = (FlxG.sound.music != null) ? FlxG.sound.music.length : 0;
		timeTxt.text = fmtTime(Conductor.songPosition) + ' / ' + fmtTime(len) + '  M' + sectionOf(Conductor.songPosition);
	}

	function fmtTime(ms:Float):String
	{
		var t:Float = Math.max(0, ms);
		var m:Int = Math.floor(t / 60000);
		var sec:Int = Math.floor((t % 60000) / 1000);
		var milli:Int = Math.floor(t % 1000);
		return m + ':' + (sec < 10 ? '0' : '') + sec + '.' + (milli < 100 ? (milli < 10 ? '00' : '0') : '') + milli;
	}

	// ============================================================ SUSTAIN: arrastrar la cola
	function createTailHandle()
	{
		tailHandle = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		tailHandle.scale.set(ChartingState.GRID_SIZE * 0.7, 8);
		tailHandle.updateHitbox();
		tailHandle.scrollFactor.x = 0;
		tailHandle.alpha = 0.9;
		tailHandle.visible = false;
		s.add(tailHandle);
	}

	function tailY(n:MetaNote):Float
		return n.y + n.height / 2 + ((n.sustainSprite != null) ? n.sustainSprite.height : 0);

	function updateTail(elapsed:Float)
	{
		var grab:Float = ChartingState.GRID_SIZE * ((#if mobile 0.6 #else 0.3 #end));

		if(!tailDragging)
		{
			tailNote = null;
			var best:Float = grab;
			for (n in s.curRenderedNotes.members)
			{
				if(n == null || !n.alive || !n.visible || n.isEvent || !n.hasSustain) continue;
				if(Math.abs(FlxG.mouse.x - (n.x + n.width / 2)) > ChartingState.GRID_SIZE / 2) continue;
				var d:Float = Math.abs(FlxG.mouse.y - tailY(n));
				if(d < best) { best = d; tailNote = n; }
			}
			// solo mientras no se esta moviendo nada ni hay menu abierto
			if(menuOpen || s.isMovingNotes || FlxG.keys.pressed.CONTROL) tailNote = null;
		}

		tailHandle.visible = (tailNote != null);
		if(tailNote == null)
		{
			tailDragging = false;
			return;
		}

		tailHandle.x = tailNote.x + tailNote.width / 2 - tailHandle.width / 2;
		tailHandle.y = tailY(tailNote) - tailHandle.height / 2;

		if(!tailDragging && FlxG.mouse.justPressed && !mouseOverUI())
		{
			tailDragging = true;
		}

		if(tailDragging)
		{
			s.ignoreClickForThisFrame = true;
			if(FlxG.mouse.pressed)
			{
				var sec:Int = sectionOf(tailNote.strumTime);
				var step:Float = s.cachedSectionCrochets[sec] / 4;
				var h:Float = FlxG.mouse.y - (tailNote.y + tailNote.height / 2);
				var g:Float = ChartingState.GRID_SIZE;
				var len:Float = (((h + g / 2) / s.curZoom) * step - g) / g;
				// al cuantizar a la rejilla actual
				var q:Float = s.cachedSectionCrochets[sec] * 4 / s.curQuant;
				len = Math.max(0, Math.round(len / q) * q);
				tailNote.setSustainLength(len, step, s.curZoom);
				if(s.selectedNotes.length == 1 && s.selectedNotes[0] == tailNote) s.susLengthStepper.value = tailNote.sustainLength;
			}
			else
			{
				tailDragging = false;
				s.showOutput('Sustain: ${Std.int(tailNote.sustainLength)} ms');
			}
		}
	}

	// ============================================================ GESTOS TACTILES
	function handleGestures():Bool
	{
		var pressed:Array<FlxTouch> = [];
		for (t in FlxG.touches.list)
			if(t != null && t.pressed) pressed.push(t);

		if(FlxG.mouse.justPressed) { pressTime = 0; pressUndoCount = s.undoActions.length; }
		else pressTime += FlxG.elapsed;

		if(pressed.length < 2)
		{
			pinchActive = false;
			return false;
		}

		var a:FlxTouch = pressed[0];
		var b:FlxTouch = pressed[1];
		var dx:Float = a.screenX - b.screenX;
		var dy:Float = a.screenY - b.screenY;
		var dist:Float = Math.sqrt(dx * dx + dy * dy);
		var midY:Float = (a.screenY + b.screenY) / 2;

		s.ignoreClickForThisFrame = true;
		if(!pinchActive)
		{
			pinchActive = true;
			pinchDist = dist;
			pinchMidY = midY;
			pinchAccum = 1;
			// si el primer dedo acaba de colocar una nota sin querer, se deshace
			if(pressTime < 0.4 && s.undoActions.length > pressUndoCount) s.undo();
			return true;
		}

		// dos dedos arriba/abajo = desplazar la cancion
		var sec:Int = sectionOf(Conductor.songPosition);
		var msPerPx:Float = s.cachedSectionCrochets[sec] / (ChartingState.GRID_SIZE * 4 * s.curZoom);
		if(Math.abs(midY - pinchMidY) > 0.5) seek(Conductor.songPosition - (midY - pinchMidY) * msPerPx);

		// pellizco = zoom del grid
		if(dist > 20 && pinchDist > 20) pinchAccum *= dist / pinchDist;
		if(pinchAccum > 1.3) { pendingZoom = 1; pinchAccum = 1; }
		else if(pinchAccum < 0.77) { pendingZoom = -1; pinchAccum = 1; }

		pinchDist = dist;
		pinchMidY = midY;
		return true;
	}

	// ============================================================ UPDATE
	public function update(elapsed:Float)
	{
		var typing:Bool = (PsychUIInputText.focusOn != null);
		zoomDir = (pendingZoom != 0) ? pendingZoom : 0;
		pendingZoom = 0;

		// Ctrl + rueda = cambiar snap (como V-Slice)
		if(!typing && FlxG.keys.pressed.CONTROL && FlxG.mouse.wheel != 0 && !mouseOverUI())
			changeQuantBy(FlxG.mouse.wheel > 0 ? 1 : -1);

		if(handleGestures()) { updatePlaybar(); return; }
		updateTail(elapsed);
		updatePlaybar();

		// ---- atajos
		if(!typing && FlxG.keys.pressed.CONTROL && !s.isMovingNotes)
		{
			if(FlxG.keys.justPressed.P) openPalette();
			else if(FlxG.keys.justPressed.F) flipNotes();
			else if(FlxG.keys.justPressed.M) mirrorHorizontal();
			else if(FlxG.keys.justPressed.G) alignToGrid();
			else if(FlxG.keys.justPressed.I) invertSelection();
			else if(FlxG.keys.pressed.SHIFT && FlxG.keys.justPressed.DELETE) removeStacked(false);
		}
		if(!typing && FlxG.keys.pressed.ALT && !s.isMovingNotes)
		{
			if(FlxG.keys.justPressed.UP) nudge(-1);
			else if(FlxG.keys.justPressed.DOWN) nudge(1);
		}
		if(!typing && FlxG.keys.pressed.SHIFT && !FlxG.keys.pressed.CONTROL)
		{
			if(FlxG.keys.justPressed.HOME) selectRelative(true);
			else if(FlxG.keys.justPressed.END) selectRelative(false);
		}

		// ---- menu contextual
		if(menuOpen)
		{
			if(mouseOverMenu()) s.ignoreClickForThisFrame = true;
			else if(FlxG.mouse.justPressed || FlxG.mouse.justPressedRight)
			{
				closeMenu();
				s.ignoreClickForThisFrame = true;
			}
		}
		else
		{
			if(FlxG.mouse.justPressedRight) rcStart.set(FlxG.mouse.screenX, FlxG.mouse.screenY);
			if(FlxG.mouse.justReleasedRight && !s.isMovingNotes && !mouseOverUI() &&
				Math.abs(FlxG.mouse.screenX - rcStart.x) < 6 && Math.abs(FlxG.mouse.screenY - rcStart.y) < 6)
			{
				selectNoteUnderMouse();
				openContextMenu(FlxG.mouse.screenX, FlxG.mouse.screenY);
			}

			#if mobile
			// mantener pulsado sobre un espacio de la cuadricula abre el menu (no hay clic derecho en movil)
			if(FlxG.mouse.justPressed) { holdTime = 0; holdStart.set(FlxG.mouse.screenX, FlxG.mouse.screenY); }
			else if(FlxG.mouse.pressed && !s.isMovingNotes && !mouseOverUI())
			{
				if(Math.abs(FlxG.mouse.screenX - holdStart.x) < 8 && Math.abs(FlxG.mouse.screenY - holdStart.y) < 8)
				{
					holdTime += elapsed;
					if(holdTime > 0.7)
					{
						holdTime = -999;
						selectNoteUnderMouse();
						openContextMenu(FlxG.mouse.screenX, FlxG.mouse.screenY);
					}
				}
				else holdTime = -999;
			}
			#end
		}

		// ---- minimapa
		miniTimer += elapsed;
		if(s.notes.length + s.events.length != miniLastCount || miniTimer > 2)
		{
			miniTimer = 0;
			redrawMinimap();
		}

		var len:Float = (FlxG.sound.music != null) ? FlxG.sound.music.length : 1;
		miniHead.y = miniBg.y + FlxMath.bound(Conductor.songPosition / Math.max(len, 1), 0, 1) * miniH;

		if(FlxG.mouse.justPressed && FlxG.mouse.overlaps(miniBg, s.camUI) && !menuOpen) miniDragging = true;
		if(miniDragging)
		{
			s.ignoreClickForThisFrame = true;
			if(FlxG.mouse.pressed)
			{
				var p:Float = FlxMath.bound((FlxG.mouse.screenY - miniBg.y) / miniH, 0, 1);
				seek(p * len);
			}
			else miniDragging = false;
		}

		updateMeasureLabels();
	}

	public function destroy()
	{
		rcStart = FlxDestroyUtil.put(rcStart);
		holdStart = FlxDestroyUtil.put(holdStart);
	}
}
