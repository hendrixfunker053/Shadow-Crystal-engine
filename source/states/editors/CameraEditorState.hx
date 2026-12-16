package states.editors;

import flixel.FlxBasic;
import flixel.util.FlxSave;
import flixel.util.FlxDestroyUtil;
import flixel.group.FlxGroup;
import flixel.input.touch.FlxTouch;
import flixel.util.FlxSpriteUtil;
import flixel.util.FlxAxes;
import flixel.addons.display.FlxBackdrop;
import openfl.display.BitmapData;
import flash.geom.Rectangle;
import flixel.FlxObject;

import flash.media.Sound;

import haxe.Json;
import haxe.Exception;

import backend.Song;
import backend.StageData;

import objects.Character;
import backend.BaseStage;
import objects.quickpanel.QuickPanelButton;
import states.stages.*;
import states.stages.objects.*;

import states.editors.content.Prompt;
import states.editors.content.FileDialogHandler;
import states.editors.content.CameraEditorData;

enum abstract CameraEditorTheme(String)
{
	var LIGHT = 'light';
	var DARK = 'dark';
	var DEFAULT = 'default';
	var VSLICE = 'vslice';
	var CUSTOM = 'custom';
	var FREEPLAY = 'freeplay';
}

typedef CamPalette =
{
	var bg:FlxColor; // fondo de pantalla (menuDesat tintado)
	var stage:FlxColor; // fondo de la vista del stage
	var panel:FlxColor; // panel de la linea de tiempo
	var rowA:FlxColor;
	var rowB:FlxColor;
	var ruler:FlxColor;
	var tick:FlxColor;
	var text:FlxColor;
	var accent:FlxColor; // cabezal, burbujas y botones principales
	var btn:FlxColor; // botones secundarios
}

typedef TapBtn =
{
	var bg:FlxSprite;
	var txt:FlxText;
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
	var circle:Bool;
	var cb:Void->Void;
	var accent:Bool;
	var tint:Int; // 0 = color del tema
	var visible:Bool;
	var hit:Float->Float->Bool; // zona de toque personalizada (sectores de la rueda); null = rectangulo / circulo
	var page:Int; // pagina de la rueda a la que pertenece (-1 = todas)
}

typedef CamBlock =
{
	var ev:CamEvent;
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
}

typedef CamNote =
{
	var t:Float;
	var data:Int;
	var who:Int; // 0 = bf, 1 = dad, 2 = gf
}

/**
 * Camera Editor: edicion visual de los eventos de camara (Focus / Zoom / Bop) con una linea de tiempo en capas,
 * basado en el Camera Editor de V-Slice pero construido con Psych-UI y los recursos de Shadow Crystal.
 *
 * Al guardar exporta un Lua a la carpeta `data/<cancion>/` de la cancion que se esta editando.
 */
class CameraEditorState extends MusicBeatState implements PsychUIEventHandler.PsychUIEvent
{
	// ---------------------------------------------------------------- layout
	// El layout se calcula en computeLayout() segun el tamano de pantalla (soporta wide).
	// Iconos de la rueda (assets/.../images/quick-panel/icons/). Cambia estos nombres si prefieres usar otros iconos del quick-panel.
	static inline var ICON_CHARTS:String = 'camera-editor-charts';
	static inline var ICON_CAMERA:String = 'camera-editor-camera';
	static inline var ICON_OPTIONS:String = 'camera-editor-options';
	static inline var ICON_BACK:String = 'camera-editor-back';

	#if mobile
	static inline var MENU_H:Int = 34;
	#else
	static inline var MENU_H:Int = 26;
	#end
	static inline var MAX_ROWS:Int = 12;
	#if mobile
	static inline var TAP_PAD:Int = 18; // margen extra alrededor de cada boton (los dedos no son precisos)
	#else
	static inline var TAP_PAD:Int = 4;
	#end

	var LEFT_W:Int = 64; // barra izquierda
	var PANEL_W:Int = 372; // panel derecho (rueda de herramientas / propiedades)
	var STAGE_H:Int = 400;
	var TOOLBAR_Y:Int = 404; // borde superior del panel de la linea de tiempo
	var RULER_Y:Int = 428;
	var RULER_H:Int = 18;
	var ROWS_Y:Int = 450;
	var ROW_H:Int = 40;
	var VISIBLE_ROWS:Int = 6;
	var LABEL_W:Int = 64;
	var EDGE_GRAB:Int = 14;
	var stageX:Int = 72;
	var playheadX:Float = 400; // el cabezal esta fijo: lo que se mueve es la linea de tiempo
	static inline var MAX_TICKS:Int = 900;

	static inline var DRAG_NONE:Int = 0;
	static inline var DRAG_SCRUB:Int = 1;
	static inline var DRAG_MOVE:Int = 2;
	static inline var DRAG_RESIZE:Int = 3;
	static inline var DRAG_MARKER:Int = 4;
	static inline var DRAG_PAN:Int = 5;
	static inline var DRAG_TLPAN:Int = 6;

	public static var quantizations:Array<Int> = [4, 8, 12, 16, 20, 24, 32, 48, 64, 96, 192];

	// ---------------------------------------------------------------- state
	/** Ancho de la vista del stage: todo lo que sobra a la derecha es para el panel (se adapta a pantallas wide). */
	var stageW:Int = 900;
	var returnToChart:Bool = false;

	// ---- personalizacion
	var uiFont:String;
	var uiTime:Float = 0;
	var lastTouchT:Float = -10;
	var lastBackT:Float = -10;
	var rowMode:Int = 1; // 0 = compacto, 1 = normal, 2 = grande
	var showLayerLabels:Bool = true;
	var layerColors:Array<String> = ['', '', ''];
	var layerMuted:Array<Bool> = [false, false, false];
	var rowAccents:Array<FlxSprite> = [];
	var bgMode:String = 'default'; // 'default' | 'checker' | 'image'
	var bgChecker:FlxBackdrop;
	var bgImage:FlxSprite;
	var layerColorInput:PsychUIInputText;
	var muteLayerBtn:PsychUIButton;
	var uiSyncing:Bool = false;
	var longPressed:Bool = false;
	var pressHold:Float = 0;
	var lastTapTime:Float = -10;
	var lastTapMX:Float = 0;
	var tapRowLayer:Int = -1;
	var pinchStartT:Float = 0;
	var pinchStartDist:Float = 0;
	var pinchStartMX:Float = 0;
	var pinchStartMY:Float = 0;
	var pinchMoved:Bool = false;

	function computeLayout()
	{
		var W:Int = FlxG.width;
		var H:Int = FlxG.height;
		LEFT_W = 64;
		PANEL_W = 372;
		STAGE_H = Std.int(H * 0.56);
		TOOLBAR_Y = STAGE_H + 4;
		RULER_Y = TOOLBAR_Y + 24;
		RULER_H = 18;
		ROWS_Y = RULER_Y + RULER_H + 4;
		ROW_H = [28, 40, 56][Std.int(FlxMath.bound(rowMode, 0, 2))];
		VISIBLE_ROWS = Std.int(Math.min(MAX_ROWS, Math.max(2, Math.floor((H - 8 - ROWS_Y) / ROW_H))));
		LABEL_W = 64;
		#if mobile
		EDGE_GRAB = 24;
		#else
		EDGE_GRAB = 12;
		#end
		stageX = LEFT_W + 8;
		stageW = Std.int(Math.max(480, W - stageX - PANEL_W - 8));
		playheadX = LABEL_W + (W - 12 - LABEL_W) * 0.35;
	}
	public function new(?returnToChart:Bool = false)
	{
		this.returnToChart = returnToChart;
		super();
	}

	var camStage:FlxCamera;
	var camUI:FlxCamera;

	var saveData:FlxSave;
	var fileDialog:FileDialogHandler = new FileDialogHandler();
	var lastFocus:PsychUIInputText;

	// datos
	var events:Array<CamEvent> = [];
	var layers:Array<String> = ['Focus', 'Zoom', 'Bop'];
	var selected:Array<CamEvent> = [];
	var clipboard:Array<CamEvent> = [];
	var undoStack:Array<String> = [];
	var redoStack:Array<String> = [];
	var unsaved:Bool = false;
	var curLayer:Int = 0;

	// cancion
	var SONG:SwagSong;
	var secTimes:Array<Float> = [0];
	var secCrochets:Array<Float> = [600];
	var secBeats:Array<Float> = [4];
	var noteList:Array<CamNote> = [];
	var notePtr:Int = 0;
	var songLength:Float = 60000;

	// stage
	var stageData:StageFile;
	var stageLayer:FlxTypedGroup<FlxBasic>;
	var stageBgRect:FlxSprite;
	public var boyfriendGroup:FlxSpriteGroup;
	public var dadGroup:FlxSpriteGroup;
	public var gfGroup:FlxSpriteGroup;
	public var boyfriend:Character;
	public var dad:Character;
	public var gf:Character;

	// ---- API que esperan los stages del juego base (BaseStage usa FlxG.state como "game")
	// (stages y variables ya vienen de MusicBeatState)
	public var camGame:FlxCamera;
	public var camHUD:FlxCamera;
	public var camOther:FlxCamera;
	public var camFollow:FlxObject = new FlxObject(0, 0, 1, 1);
	public var defaultCamZoom:Float = 1;
	public var unspawnNotes:Array<Dynamic> = [];
	public var paused:Bool = false;
	public var songName:String = '';
	public var inCutscene:Bool = false;
	public var canPause:Bool = false;
	var stageMembers:Array<FlxBasic> = [];
	var vsliceStage:Bool = false;
	var stageZoom:Float = 0.9;
	var cameraSpeed:Float = 1;
	var bfCamOffset:Array<Float> = [0, 0];
	var dadCamOffset:Array<Float> = [0, 0];
	var gfCamOffset:Array<Float> = [0, 0];

	var vocals:FlxSound = new FlxSound();
	var opponentVocals:FlxSound = new FlxSound();
	var playing:Bool = false;
	var playbackRate:Float = 1;

	// simulacion de camara
	var simX:Float = 0;
	var simY:Float = 0;
	var simZoom:Float = 1;
	var simBop:Float = 1;
	var bopOffset:Float = 0;
	var posForced:Bool = false;
	var pFromX:Float = 0;
	var pFromY:Float = 0;
	var pToX:Float = 0;
	var pToY:Float = 0;
	var pT0:Float = 0;
	var pDur:Float = 0;
	var pClassic:Bool = false;
	var pInstant:Bool = false;
	var pEase:Float->Float;
	var zFrom:Float = 1;
	var zTo:Float = 1;
	var zT0:Float = 0;
	var zDur:Float = 0;
	var zInstant:Bool = true;
	var zEase:Float->Float;
	var sortedEvents:Array<CamEvent> = [];
	var sortedDirty:Bool = true;

	// vista
	var cameraViewMode:Bool = false;
	var showPassepartout:Bool = true;
	var showGrid:Bool = true;
	var followPlayhead:Bool = true;
	var viewCX:Float = 640;
	var viewCY:Float = 360;
	var viewZoom:Float = 0.5;

	// timeline
	var tlScroll:Float = 0;
	var pxPerMs:Float = 0.1;
	var layerScroll:Int = 0;
	var snapIndex:Int = 3;
	var timelineDirty:Bool = true;
	var blocks:Array<CamBlock> = [];

	// interaccion
	var dragMode:Int = DRAG_NONE;
	var dragStartMX:Float = 0;
	var dragStartMY:Float = 0;
	var dragAnchor:CamEvent = null;
	var dragOrig:Array<{ev:CamEvent, time:Float, layer:Int, duration:Float}> = [];
	var dragSnapshot:String = null;
	var dragCommitted:Bool = false;
	var panStartCX:Float = 0;
	var panStartCY:Float = 0;
	var holdUntil:Map<Int, Float> = [0 => 0.0, 1 => 0.0, 2 => 0.0];

	// tactil
	var multiSelect:Bool = false;
	var multiButton:TapBtn;
	var pinchActive:Bool = false;
	var pinchMaxFingers:Int = 0;
	var panByTouch:Bool = false;
	var pinchDist:Float = 0;
	var pinchMidX:Float = 0;
	var pinchMidY:Float = 0;
	var tapButtons:Array<TapBtn> = [];
	var pressedTap:TapBtn = null;
	var panelForced:Bool = false;
	var leftBarBg:FlxSprite;
	var wheelBg:FlxSprite;
	var wheelTaps:Array<TapBtn> = [];
	var wheelLines:FlxSprite;
	var wheelPage:Int = 0; // 0 = menu principal, 1 = eventos de camara
	var chipTaps:Array<TapBtn> = [];
	var closeBoxBtn:TapBtn;
	var fitButton:TapBtn;
	var curBubble:FlxSprite;
	var curBubbleTxt:FlxText;
	var totalBubble:FlxSprite;
	var totalBubbleTxt:FlxText;
	var rightPanning:Bool = false;
	var tlPanStartScroll:Float = 0;
	var tlPanMoved:Bool = false;
	var tlPanStartTime:Float = 0;

	// tema
	var theme:CameraEditorTheme = DEFAULT;
	var palette:CamPalette;

	// ---------------------------------------------------------------- sprites / ui
	var bg:FlxSprite;
	var tlBg:FlxSprite;
	var rulerBg:FlxSprite;
	var rowBgs:Array<FlxSprite> = [];
	var rowLabels:Array<FlxText> = [];
	var tickSprites:Array<FlxSprite> = [];
	var gridSprites:Array<FlxSprite> = [];
	var tickTexts:Array<FlxText> = [];
	var blockSprites:Array<FlxSprite> = [];
	var blockOutlines:Array<FlxSprite> = [];
	var blockLabels:Array<FlxText> = [];
	var playhead:FlxSprite;
	var playheadTop:FlxSprite;
	var themedTexts:Array<FlxText> = [];

	var rectBorders:Array<FlxSprite> = [];
	var dimRects:Array<FlxSprite> = [];
	var rectLabel:FlxText;
	var markerH:FlxSprite;
	var markerV:FlxSprite;
	var markerDot:FlxSprite;
	var infoText:FlxText;
	var outputTxt:FlxText;
	var outputAlpha:Float = 0;
	var timeText:FlxText;
	var playButton:TapBtn;
	var snapButton:TapBtn;
	var viewButton:TapBtn;

	var mainBox:PsychUIBox;
	var upperBox:PsychUIBox;
	var mainBoxPosition:FlxPoint = FlxPoint.get(910, 8);

	// panel de evento
	var evInfoText:FlxText;
	var evTimeStepper:PsychUINumericStepper;
	var evLayerStepper:PsychUINumericStepper;
	var focusTargetDD:PsychUIDropDownMenu;
	var focusXStepper:PsychUINumericStepper;
	var focusYStepper:PsychUINumericStepper;
	var focusDurStepper:PsychUINumericStepper;
	var focusEaseDD:PsychUIDropDownMenu;
	var zoomStepper:PsychUINumericStepper;
	var zoomModeDD:PsychUIDropDownMenu;
	var zoomDurStepper:PsychUINumericStepper;
	var zoomEaseDD:PsychUIDropDownMenu;
	var bopStepper:PsychUINumericStepper;
	var commonWidgets:Array<FlxSprite> = [];
	var focusWidgets:Array<FlxSprite> = [];
	var zoomWidgets:Array<FlxSprite> = [];
	var bopWidgets:Array<FlxSprite> = [];

	// panel capas / cancion
	var layerDD:PsychUIDropDownMenu;
	var layerNameInput:PsychUIInputText;
	var songInfoText:FlxText;
	var songNameInput:PsychUIInputText;
	var diffInput:PsychUIInputText;
	var instVolStepper:PsychUINumericStepper;
	var voicesVolStepper:PsychUINumericStepper;
	var playbackSlider:PsychUISlider;
	var viewToggleButtons:Map<String, PsychUIButton> = [];

	// =================================================================== CREATE
	override function create()
	{
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		if(Difficulty.list.length < 1) Difficulty.resetList();
		persistentUpdate = false;
		FlxG.mouse.visible = true;
		FlxG.sound.list.add(vocals);
		FlxG.sound.list.add(opponentVocals);
		vocals.autoDestroy = false;
		vocals.looped = true;
		opponentVocals.autoDestroy = false;
		opponentVocals.looped = true;

		uiFont = QuickPanelButton.panelFont();
		saveData = new FlxSave();
		saveData.bind('camera_editor_data', CoolUtil.getSavePath());
		if(saveData.data.rowMode != null) rowMode = Std.int(FlxMath.bound(saveData.data.rowMode, 0, 2));
		computeLayout();
		mainBoxPosition.set(FlxG.width - 366, 4);

		initPsychCamera();
		camStage = new FlxCamera(stageX, 0, stageW, STAGE_H);
		FlxG.cameras.add(camStage, false);
		camUI = new FlxCamera();
		camUI.bgColor.alpha = 0;
		FlxG.cameras.add(camUI, false);
		camGame = camStage;
		camHUD = camOther = camUI;

		if(saveData.data.customBgColor == null) saveData.data.customBgColor = '303030';
		if(saveData.data.customRowColors == null || saveData.data.customRowColors.length < 2)
			saveData.data.customRowColors = ['2B2B2B', '353535'];
		if(saveData.data.customAccentColor == null) saveData.data.customAccentColor = '00D8FF';
		if(saveData.data.showLayerLabels != null) showLayerLabels = saveData.data.showLayerLabels;
		if(saveData.data.bgMode != null) bgMode = saveData.data.bgMode;
		if(saveData.data.typeColors != null)
		{
			for (t in CamEventType.ALL)
			{
				var c:String = Reflect.field(saveData.data.typeColors, t);
				if(c != null && c.length == 6) CamEventType.setColor(t, CoolUtil.colorFromString(c));
			}
		}
		if(saveData.data.cameraView != null) cameraViewMode = saveData.data.cameraView;
		if(saveData.data.passepartout != null) showPassepartout = saveData.data.passepartout;
		if(saveData.data.showGrid != null) showGrid = saveData.data.showGrid;
		if(saveData.data.followPlayhead != null) followPlayhead = saveData.data.followPlayhead;
		if(saveData.data.snapIndex != null) snapIndex = Std.int(FlxMath.bound(saveData.data.snapIndex, 0, quantizations.length - 1));

		bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.scrollFactor.set();
		add(bg);
		mobile.WideScreen.fit(bg);
		buildBackgrounds();

		// --- cancion
		if(PlayState.SONG == null) createEmptySong();
		SONG = PlayState.SONG;
		prepareSong();

		// --- stage
		stageBgRect = new FlxSprite(-4000, -3000).makeGraphic(1, 1, FlxColor.WHITE);
		stageBgRect.scale.set(9000, 7000);
		stageBgRect.updateHitbox();
		stageBgRect.cameras = [camStage];
		stageBgRect.scrollFactor.set();
		stageBgRect.visible = false; // solo se usa de fondo si el stage no trae objetos
		add(stageBgRect);
		stageLayer = new FlxTypedGroup<FlxBasic>();
		add(stageLayer);
		buildStage();

		// --- ui base
		buildTimelineUI();
		buildStageOverlay();
		buildVideoUI();

		infoText = new FlxText(stageX + 8, 34, stageW - 16, '', 14);
		infoText.setFormat(uiFont, 14, FlxColor.WHITE, LEFT, OUTLINE_FAST, FlxColor.BLACK);
		infoText.borderSize = 1.5;
		infoText.scrollFactor.set();
		infoText.cameras = [camUI];
		add(infoText);

		mainBox = new PsychUIBox(mainBoxPosition.x, mainBoxPosition.y, 360, Std.int(Math.max(320, STAGE_H - 76)), ['Event', 'Layers', 'Song', 'Style']);
		mainBox.scrollFactor.set();
		mainBox.cameras = [camUI];
		add(mainBox);
		mainBox.canMove = false;
		mainBox.visible = mainBox.active = false;

		upperBox = new PsychUIBox(stageX + 4, 8, 300, 450, ['File', 'Edit', 'View']);
		upperBox.scrollFactor.set();
		upperBox.isMinimized = true;
		upperBox.minimizeOnFocusLost = true;
		upperBox.canMove = false;
		upperBox.cameras = [camUI];
		upperBox.bg.visible = false;
		add(upperBox);

		outputTxt = new FlxText(stageX + 8, STAGE_H - 26, stageW - 16, '', 16);
		outputTxt.borderSize = 2;
		outputTxt.borderStyle = OUTLINE_FAST;
		outputTxt.scrollFactor.set();
		outputTxt.cameras = [camUI];
		outputTxt.alpha = 0;
		add(outputTxt);

		addEventTab();
		addLayersTab();
		addSongTab();
		addStyleTab();
		addFileTab();
		addEditTab();
		addViewTab();

		changeTheme(saveData.data.theme != null ? saveData.data.theme : FREEPLAY, false);

		applyBackground();
		loadMusic();
		loadFromSongFolder(false);
		onSelectionChanged();
		resetFreeView();
		refreshSnapButton();
		refreshViewButtons();
		seekTo(0);

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Camera Editor', 'Song: ' + SONG.song);
		#end

		applyFontTo(this);
		super.create();
	}

	// =================================================================== SONG / STAGE
	function createEmptySong()
	{
		var song:SwagSong = {
			song: 'Test',
			notes: [],
			events: [],
			bpm: 150,
			needsVoices: true,
			speed: 1,
			offset: 0,

			player1: 'bf',
			player2: 'dad',
			gfVersion: 'gf',
			stage: 'stage',
			format: 'psych_v1'
		};
		for (i in 0...16)
			song.notes.push({sectionNotes: [], sectionBeats: 4, mustHitSection: (i % 2 == 0)});
		Song.chartPath = null;
		PlayState.SONG = song;
	}

	function prepareSong()
	{
		Conductor.mapBPMChanges(SONG);
		Conductor.bpm = SONG.bpm;
		computeSections();
		buildNoteList();
	}

	function computeSections()
	{
		secTimes = [];
		secCrochets = [];
		secBeats = [];

		var time:Float = 0;
		var bpm:Float = SONG.bpm;
		if(SONG.notes != null)
		{
			for (section in SONG.notes)
			{
				var beats:Null<Float> = cast section.sectionBeats;
				if(beats == null || Math.isNaN(beats) || beats <= 0) beats = 4;
				if(section.changeBPM == true && section.bpm > 0) bpm = section.bpm;

				var crochet:Float = Conductor.calculateCrochet(bpm);
				secTimes.push(time);
				secCrochets.push(crochet);
				secBeats.push(beats);
				time += crochet * beats;
			}
		}

		if(secTimes.length < 1)
		{
			secTimes.push(0);
			secCrochets.push(Conductor.calculateCrochet(SONG.bpm));
			secBeats.push(4);
		}
		songLength = Math.max(time, 1000);
	}

	function sectionAt(t:Float):Int
	{
		var idx:Int = 0;
		for (i in 0...secTimes.length)
		{
			if(secTimes[i] <= t) idx = i;
			else break;
		}
		return idx;
	}

	function stepMsAt(t:Float):Float
		return secCrochets[sectionAt(t)] / 4;

	function snapTime(t:Float):Float
	{
		var sec:Int = sectionAt(t);
		var q:Float = secCrochets[sec] * 4 / quantizations[snapIndex];
		var rel:Float = t - secTimes[sec];
		return Math.max(0, secTimes[sec] + Math.round(rel / q) * q);
	}

	function snapStepMs():Float
		return secCrochets[sectionAt(Conductor.songPosition)] * 4 / quantizations[snapIndex];

	function buildNoteList()
	{
		noteList = [];
		if(SONG.notes == null) return;
		for (section in SONG.notes)
		{
			if(section == null || section.sectionNotes == null) continue;
			for (n in section.sectionNotes)
			{
				var data:Int = Std.int(n[1]);
				var who:Int = (data < 4) ? 0 : (section.gfSection == true ? 2 : 1);
				noteList.push({t: n[0], data: data % 4, who: who});
			}
		}
		noteList.sort(function(a:CamNote, b:CamNote) return (a.t < b.t) ? -1 : ((a.t > b.t) ? 1 : 0));
	}

	function buildStage()
	{
		// limpiar lo anterior (al recargar)
		for (m in stageMembers)
		{
			remove(m, true);
			FlxDestroyUtil.destroy(m);
		}
		stageMembers = [];
		for (st in stages) FlxDestroyUtil.destroy(st);
		stages = [];
		variables.clear();
		boyfriend = dad = gf = null;

		var stageName:String = SONG.stage;
		if(stageName == null || stageName.length < 1)
			stageName = StageData.vanillaSongStage(Paths.formatToSongPath(Song.loadedSongName != null ? Song.loadedSongName : SONG.song));
		SONG.stage = stageName;
		songName = Paths.formatToSongPath(SONG.song);

		stageData = StageData.getStageFile(stageName);
		var directory:String = 'shared';
		if(stageData.directory != null && stageData.directory.length > 0) directory = stageData.directory;
		Paths.setCurrentLevel(directory);

		// los stages del juego base consultan estos valores estaticos
		PlayState.curStage = stageName;
		PlayState.stageUI = "normal";
		if(stageData.stageUI != null && stageData.stageUI.trim().length > 0) PlayState.stageUI = stageData.stageUI;
		else if(stageData.isPixelStage == true) PlayState.stageUI = "pixel";

		vsliceStage = (stageData._editorMeta != null && Reflect.field(stageData._editorMeta, 'vsliceAnchor') == true);
		stageZoom = stageData.defaultZoom;
		defaultCamZoom = stageZoom;
		cameraSpeed = (stageData.camera_speed != null) ? stageData.camera_speed : 1;
		bfCamOffset = stageData.camera_boyfriend != null ? stageData.camera_boyfriend : [0, 0];
		dadCamOffset = stageData.camera_opponent != null ? stageData.camera_opponent : [0, 0];
		gfCamOffset = stageData.camera_girlfriend != null ? stageData.camera_girlfriend : [0, 0];

		boyfriendGroup = new FlxSpriteGroup(stageData.boyfriend[0], stageData.boyfriend[1]);
		dadGroup = new FlxSpriteGroup(stageData.opponent[0], stageData.opponent[1]);
		gfGroup = new FlxSpriteGroup(stageData.girlfriend[0], stageData.girlfriend[1]);

		var before:Int = members.length;

		// ---- stages del juego base (codigo) o de mods (la misma lista que PlayState)
		try
		{
			switch(stageName)
			{
				case 'stage': new StageWeek1();
				case 'spooky': new Spooky();
				case 'philly': new Philly();
				case 'limo': new Limo();
				case 'mall': new Mall();
				case 'mallEvil': new MallEvil();
				case 'school': new School();
				case 'schoolEvil': new SchoolEvil();
				case 'tank': new Tank();
				case 'phillyStreets': new PhillyStreets();
				case 'phillyBlazin': new PhillyBlazin();
				case 'sserafim': new Sserafim();
			}
		}
		catch(e:Dynamic)
		{
			trace('Camera Editor: base stage "$stageName" could not be fully built in the editor: $e');
			showOutput('Stage "$stageName" built partially (some effects need the real game).', true);
		}

		try
		{
			if(!stageData.hide_girlfriend)
			{
				if(SONG.gfVersion == null || SONG.gfVersion.length < 1) SONG.gfVersion = 'gf';
				gf = new Character(0, 0, SONG.gfVersion);
				startCharacterPos(gf);
				gfGroup.scrollFactor.set(0.95, 0.95);
				gfGroup.add(gf);
			}

			dad = new Character(0, 0, SONG.player2);
			startCharacterPos(dad, true);
			dadGroup.add(dad);

			boyfriend = new Character(0, 0, SONG.player1, true);
			startCharacterPos(boyfriend);
			boyfriendGroup.add(boyfriend);
		}
		catch(e:Dynamic)
		{
			trace('Camera Editor: error creating characters: $e');
		}

		if(stageData.objects != null && stageData.objects.length > 0)
		{
			var list:Map<String, FlxSprite> = StageData.addObjectsToState(stageData.objects, !stageData.hide_girlfriend ? gfGroup : null, dadGroup, boyfriendGroup, this);
			for (key => spr in list)
				if(!StageData.reservedNames.contains(key)) variables.set(key, spr);
		}
		else
		{
			add(gfGroup);
			add(dadGroup);
			add(boyfriendGroup);
		}

		for (st in stages)
		{
			try st.createPost() catch(e:Dynamic) { trace('Camera Editor: createPost error: $e'); }
		}

		// todo lo que el stage agrego al estado se dibuja en la vista del stage
		stageMembers = [];
		for (i in before...members.length)
		{
			var m:FlxBasic = members[i];
			if(m == null) continue;
			Reflect.setProperty(m, 'cameras', [camStage]);
			stageMembers.push(m);
		}
		stageBgRect.visible = (stageMembers.length <= 3);
		for (c in [gf, dad, boyfriend])
			if(c != null) c.cameras = [camStage];
	}

	function startCharacterPos(char:Character, ?gfCheck:Bool = false)
	{
		if(gfCheck && char.curCharacter.startsWith('gf'))
		{
			char.setPosition(stageData.girlfriend[0], stageData.girlfriend[1]);
			char.scrollFactor.set(0.95, 0.95);
			char.danceEveryNumBeats = 2;
		}
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];

		if(vsliceStage)
		{
			char.x -= char.width / 2;
			char.y -= char.height;
		}
	}

	/** Punto al que el juego llevaria la camara para cada personaje (misma formula que PlayState.moveCamera). */
	function charPoint(who:Int, out:FlxPoint):FlxPoint
	{
		switch(who)
		{
			case 2:
				if(gf != null)
					return out.set(gf.x + gf.width * 0.5 + gf.cameraPosition[0] + gfCamOffset[0], gf.y + gf.height * 0.5 + gf.cameraPosition[1] + gfCamOffset[1]);
				who = 0;
			case 1:
				if(dad != null)
					return out.set(dad.x + dad.width * 0.5 + 150 + dad.cameraPosition[0] + dadCamOffset[0], dad.y + dad.height * 0.5 - 100 + dad.cameraPosition[1] + dadCamOffset[1]);
				who = 0;
		}
		if(boyfriend != null)
			return out.set(boyfriend.x + boyfriend.width * 0.5 - 100 - (boyfriend.cameraPosition[0] - bfCamOffset[0]), boyfriend.y + boyfriend.height * 0.5 - 100 + boyfriend.cameraPosition[1] + bfCamOffset[1]);
		return out.set(640, 360);
	}

	var _tmpPoint:FlxPoint = FlxPoint.get();
	var _tmpPoint2:FlxPoint = FlxPoint.get();

	function eventTarget(ev:CamEvent, out:FlxPoint):FlxPoint
	{
		if(ev.char < 0) return out.set(ev.x, ev.y);
		charPoint(ev.char, out);
		return out.set(out.x + ev.x, out.y + ev.y);
	}

	function sectionPoint(time:Float, out:FlxPoint):FlxPoint
	{
		var sec:Int = sectionAt(time);
		var target:FlxPoint = sectionTarget(sec, _tmpPoint2);
		if(sec > 0)
		{
			var prev:FlxPoint = sectionTarget(sec - 1, out);
			var dt:Float = Math.max(0, time - secTimes[sec]) / 1000;
			var k:Float = 1 - Math.exp(-dt * 2.45 * cameraSpeed);
			return out.set(prev.x + (target.x - prev.x) * k, prev.y + (target.y - prev.y) * k);
		}
		return out.set(target.x, target.y);
	}

	function sectionTarget(sec:Int, out:FlxPoint):FlxPoint
	{
		var section:SwagSection = (SONG.notes != null) ? SONG.notes[sec] : null;
		if(section == null) return charPoint(0, out);
		if(section.gfSection == true && gf != null) return charPoint(2, out);
		return charPoint(section.mustHitSection ? 0 : 1, out);
	}

	// =================================================================== SIMULATION
	function evalPos(time:Float, out:FlxPoint):FlxPoint
	{
		if(!posForced) return sectionPoint(time, out);
		var dt:Float = time - pT0;
		if(pInstant || dt < 0) return out.set(pInstant ? pToX : pFromX, pInstant ? pToY : pFromY);
		if(pClassic)
		{
			var k:Float = 1 - Math.exp(-(dt / 1000) * 2.45 * cameraSpeed);
			return out.set(pFromX + (pToX - pFromX) * k, pFromY + (pToY - pFromY) * k);
		}
		var p:Float = (pDur <= 0) ? 1 : FlxMath.bound(dt / pDur, 0, 1);
		p = pEase(p);
		return out.set(pFromX + (pToX - pFromX) * p, pFromY + (pToY - pFromY) * p);
	}

	function evalZoom(time:Float):Float
	{
		if(zInstant) return zTo;
		var dt:Float = time - zT0;
		if(dt < 0) return zFrom;
		var p:Float = (zDur <= 0) ? 1 : FlxMath.bound(dt / zDur, 0, 1);
		return zFrom + (zTo - zFrom) * zEase(p);
	}

	function simulate(t:Float)
	{
		if(sortedDirty)
		{
			sortedEvents = [for (e in events) if(!isMuted(e.layer)) e];
			sortedEvents.sort(CamEvent.sortByTime);
			sortedDirty = false;
		}

		posForced = false;
		pInstant = true;
		pClassic = false;
		zFrom = zTo = stageZoom;
		zInstant = true;
		zEase = FlxEase.linear;
		pEase = FlxEase.linear;
		simBop = 1;

		for (ev in sortedEvents)
		{
			if(ev.time > t) break;

			var stepMs:Float = stepMsAt(ev.time);
			switch(ev.type)
			{
				case 'FocusCamera':
					var cur:FlxPoint = evalPos(ev.time, _tmpPoint);
					pFromX = cur.x;
					pFromY = cur.y;
					var target:FlxPoint = eventTarget(ev, _tmpPoint2);
					pToX = target.x;
					pToY = target.y;
					pT0 = ev.time;
					pClassic = (ev.ease == 'CLASSIC');
					pDur = ev.durationMs(stepMs);
					pInstant = (ev.ease == 'INSTANT') || (!pClassic && pDur <= 0);
					pEase = CamEvent.getEase(ev.ease);
					posForced = true;

				case 'ZoomCamera':
					zFrom = evalZoom(ev.time);
					zTo = (ev.mode == 'stage') ? ev.zoom * stageZoom : ev.zoom;
					zT0 = ev.time;
					zDur = ev.durationMs(stepMs);
					zInstant = (ev.ease == 'INSTANT') || zDur <= 0;
					zEase = CamEvent.getEase(ev.ease);

				case 'SetCameraBop':
					simBop = ev.intensity;
			}
		}

		var pos:FlxPoint = evalPos(t, _tmpPoint);
		simX = pos.x;
		simY = pos.y;
		simZoom = evalZoom(t);
	}

	// =================================================================== AUDIO
	function loadMusic()
	{
		setPlaying(false);
		var time:Float = Conductor.songPosition;
		try
		{
			FlxG.sound.playMusic(Paths.inst(SONG.song), 0);
			FlxG.sound.music.pause();
			FlxG.sound.music.time = time;
			FlxG.sound.music.onComplete = function() { setPlaying(false); seekTo(0); };
			songLength = Math.max(songLength, FlxG.sound.music.length);
		}
		catch(e:Dynamic)
		{
			FlxG.log.error('Camera Editor: error loading song: $e');
			showOutput('Could not load the instrumental of "${SONG.song}". You can still edit events.', true);
		}

		@:privateAccess vocals.cleanup(true);
		@:privateAccess opponentVocals.cleanup(true);
		if(SONG.needsVoices)
		{
			try
			{
				var bfFile:String = (boyfriend != null && boyfriend.vocalsFile != null && boyfriend.vocalsFile.length > 0) ? boyfriend.vocalsFile : 'Player';
				var playerVocals:Sound = Paths.voices(SONG.song, bfFile);
				vocals.loadEmbedded(playerVocals != null ? playerVocals : Paths.voices(SONG.song));
				vocals.volume = 0;
				vocals.play();
				vocals.pause();
				vocals.time = time;

				var dadFile:String = (dad != null && dad.vocalsFile != null && dad.vocalsFile.length > 0) ? dad.vocalsFile : 'Opponent';
				var oppVocals:Sound = Paths.voices(SONG.song, dadFile);
				if(oppVocals != null && oppVocals.length > 0)
				{
					opponentVocals.loadEmbedded(oppVocals);
					opponentVocals.volume = 0;
					opponentVocals.play();
					opponentVocals.pause();
					opponentVocals.time = time;
				}
			}
			catch(e:Dynamic) {}
		}
		updateAudioVolume();
		setPitch();
	}

	function updateAudioVolume()
	{
		var inst:Float = (instVolStepper != null) ? instVolStepper.value : 0.6;
		var voc:Float = (voicesVolStepper != null) ? voicesVolStepper.value : 1;
		if(FlxG.sound.music != null) FlxG.sound.music.volume = inst;
		vocals.volume = voc;
		opponentVocals.volume = voc;
	}

	function setPitch()
	{
		#if FLX_PITCH
		if(FlxG.sound.music != null) FlxG.sound.music.pitch = playbackRate;
		vocals.pitch = playbackRate;
		opponentVocals.pitch = playbackRate;
		#end
	}

	function setPlaying(doPlay:Bool)
	{
		playing = doPlay;
		if(FlxG.sound.music == null) return;

		vocals.time = FlxG.sound.music.time;
		opponentVocals.time = FlxG.sound.music.time;

		if(doPlay)
		{
			FlxG.sound.music.play();
			if(FlxG.sound.music.time < vocals.length) vocals.play(true, FlxG.sound.music.time);
			if(FlxG.sound.music.time < opponentVocals.length) opponentVocals.play(true, FlxG.sound.music.time);
			updateAudioVolume();
		}
		else
		{
			FlxG.sound.music.pause();
			vocals.pause();
			opponentVocals.pause();
			for (k in holdUntil.keys()) holdUntil.set(k, 0.0);
		}
		if(playButton != null) playButton.txt.text = doPlay ? 'II' : '>';
	}

	function seekTo(time:Float)
	{
		time = FlxMath.bound(time, 0, Math.max(songLength - 1, 0));
		Conductor.songPosition = time;
		if(FlxG.sound.music != null)
		{
			FlxG.sound.music.time = time;
			vocals.time = time;
			opponentVocals.time = time;
		}
		notePtr = 0;
		while(notePtr < noteList.length && noteList[notePtr].t < time) notePtr++;
		for (k in holdUntil.keys()) holdUntil.set(k, 0.0);
		timelineDirty = true;
	}

	// =================================================================== THEMES
	function getPalette(t:CameraEditorTheme):CamPalette
	{
		switch(t)
		{
			case FREEPLAY:
				return {bg: 0xFF14102B, stage: 0xFF0A0817, panel: 0xFF1B1536, rowA: 0xFF211A40, rowB: 0xFF282050, ruler: 0xFF120E26, tick: 0xFF8F86C9, text: 0xFFFFFFFF, accent: 0xFF00D8FF, btn: 0xFF2C2354};
			case LIGHT:
				return {bg: 0xFFA0A0A0, stage: 0xFFBDBDBD, panel: 0xFFC8C8C8, rowA: 0xFFDFDFDF, rowB: 0xFFBFBFBF, ruler: 0xFF9A9A9A, tick: 0xFF404040, text: 0xFF101010, accent: 0xFF2F6BFF, btn: 0xFFB0B0B0};
			case DARK:
				return {bg: 0xFF181818, stage: 0xFF000000, panel: 0xFF0E0E0E, rowA: 0xFF161616, rowB: 0xFF1E1E1E, ruler: 0xFF0A0A0A, tick: 0xFF777777, text: 0xFFFFFFFF, accent: 0xFFFF4040, btn: 0xFF2A2A2A};
			case VSLICE:
				return {bg: 0xFF673AB7, stage: 0xFF4A2D8C, panel: 0xFF2A1A4D, rowA: 0xFF3B2A66, rowB: 0xFF462F7A, ruler: 0xFF24153F, tick: 0xFFB9A3E8, text: 0xFFFFFFFF, accent: 0xFFFFD863, btn: 0xFF54379A};
			case CUSTOM:
				var base:FlxColor = CoolUtil.colorFromString(saveData.data.customBgColor);
				var rowA:FlxColor = CoolUtil.colorFromString(saveData.data.customRowColors[0]);
				var rowB:FlxColor = CoolUtil.colorFromString(saveData.data.customRowColors[1]);
				var acc:FlxColor = CoolUtil.colorFromString(saveData.data.customAccentColor);
				var lum:Float = (0.299 * rowA.red + 0.587 * rowA.green + 0.114 * rowA.blue) / 255;
				return {
					bg: base,
					stage: FlxColor.interpolate(base, FlxColor.BLACK, 0.4),
					panel: FlxColor.interpolate(rowA, FlxColor.BLACK, 0.2),
					rowA: rowA,
					rowB: rowB,
					ruler: FlxColor.interpolate(rowA, FlxColor.BLACK, 0.4),
					tick: lum > 0.5 ? 0xFF303030 : 0xFFBBBBBB,
					text: lum > 0.5 ? 0xFF101010 : 0xFFFFFFFF,
					accent: acc,
					btn: FlxColor.interpolate(rowA, lum > 0.5 ? FlxColor.BLACK : FlxColor.WHITE, 0.14)
				};
			default:
				return {bg: 0xFF303030, stage: 0xFF1A1A1A, panel: 0xFF202020, rowA: 0xFF2B2B2B, rowB: 0xFF353535, ruler: 0xFF181818, tick: 0xFF8A8A8A, text: 0xFFFFFFFF, accent: 0xFFFF4A4A, btn: 0xFF3A3A3A};
		}
	}

	function changeTheme(changeTo:CameraEditorTheme, ?doSave:Bool = true)
	{
		theme = changeTo;
		saveData.data.theme = changeTo;
		if(doSave) saveData.flush();

		palette = getPalette(theme);
		bg.color = FlxColor.interpolate(palette.bg, FlxColor.BLACK, 0.35);
		camStage.bgColor = palette.stage;
		stageBgRect.color = palette.stage;
		tlBg.color = palette.panel;
		rulerBg.color = palette.ruler;
		if(leftBarBg != null) leftBarBg.color = palette.panel;
		playhead.color = palette.accent;
		if(curBubble != null) curBubble.color = palette.accent;
		if(curBubbleTxt != null) curBubbleTxt.color = FlxColor.WHITE;
		for (txt in themedTexts) txt.color = palette.text;
		for (spr in tickSprites) spr.color = palette.tick;
		if(bgChecker != null) bgChecker.color = FlxColor.interpolate(FlxColor.WHITE, palette.accent, 0.45);
		for (b in tapButtons) paintTap(b);
		timelineDirty = true;
	}

	// =================================================================== TIMELINE UI
	function makeRect(x:Float, y:Float, w:Float, h:Float, color:FlxColor, ?alpha:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.WHITE);
		spr.scale.set(w, h);
		spr.updateHitbox();
		spr.x = x;
		spr.y = y;
		spr.color = color;
		spr.alpha = alpha;
		spr.scrollFactor.set();
		spr.cameras = [camUI];
		return spr;
	}

	function setRect(spr:FlxSprite, x:Float, y:Float, w:Float, h:Float)
	{
		spr.scale.set(Math.max(w, 0), Math.max(h, 0));
		spr.updateHitbox();
		spr.x = x;
		spr.y = y;
	}

	function makeText(x:Float, y:Float, w:Float, text:String, size:Int = 12, ?themed:Bool = true):FlxText
	{
		var txt:FlxText = new FlxText(x, y, w, text, size);
		txt.font = uiFont;
		txt.scrollFactor.set();
		txt.cameras = [camUI];
		if(themed) themedTexts.push(txt);
		return txt;
	}

	function buildTimelineUI()
	{
		var tw:Int = FlxG.width - 12 - LABEL_W;

		tlBg = makeRect(6, TOOLBAR_Y, FlxG.width - 12, FlxG.height - TOOLBAR_Y - 6, FlxColor.WHITE, 1);
		add(tlBg);

		rulerBg = makeRect(LABEL_W, RULER_Y, tw, RULER_H, FlxColor.WHITE, 1);
		add(rulerBg);

		for (i in 0...MAX_ROWS)
		{
			var row:FlxSprite = makeRect(LABEL_W, ROWS_Y + i * ROW_H, tw, ROW_H - 2, FlxColor.WHITE, 1);
			row.visible = false;
			rowBgs.push(row);
			add(row);
		}
		for (i in 0...MAX_ROWS)
		{
			var accent:FlxSprite = makeRect(LABEL_W, ROWS_Y + i * ROW_H, 5, ROW_H - 2, FlxColor.WHITE, 1);
			accent.visible = false;
			rowAccents.push(accent);
			add(accent);
		}

		for (i in 0...MAX_TICKS)
		{
			var grid:FlxSprite = makeRect(0, ROWS_Y, 1, VISIBLE_ROWS * ROW_H, FlxColor.WHITE, 0.2);
			grid.visible = false;
			gridSprites.push(grid);
			add(grid);
		}

		for (i in 0...MAX_TICKS)
		{
			var tick:FlxSprite = makeRect(0, RULER_Y, 1, RULER_H, FlxColor.WHITE, 0.9);
			tick.visible = false;
			tickSprites.push(tick);
			add(tick);
		}

		for (i in 0...80)
		{
			var txt:FlxText = makeText(0, RULER_Y + 2, 40, '', 10);
			txt.visible = false;
			tickTexts.push(txt);
			add(txt);
		}

		for (i in 0...MAX_ROWS)
		{
			var lbl:FlxText = makeText(LABEL_W + 10, ROWS_Y + i * ROW_H + 3, 220, '', 11);
			lbl.alpha = 0.75;
			rowLabels.push(lbl);
			add(lbl);
		}

		// cabezal fijo + burbujas de tiempo (rojo/acento = tiempo actual, blanco = duracion total)
		playhead = makeRect(playheadX - 1, TOOLBAR_Y + 20, 2, FlxG.height - TOOLBAR_Y - 26, 0xFFFF3B3B, 1);
		add(playhead);

		curBubble = makePill(120, 22);
		curBubble.setPosition(playheadX - 60, TOOLBAR_Y + 2);
		add(curBubble);
		curBubbleTxt = new FlxText(curBubble.x, curBubble.y + 3, 120, '00:00.000', 14);
		curBubbleTxt.alignment = CENTER;
		curBubbleTxt.setFormat(uiFont, 14, FlxColor.WHITE, CENTER);
		curBubbleTxt.bold = true;
		curBubbleTxt.scrollFactor.set();
		curBubbleTxt.cameras = [camUI];
		add(curBubbleTxt);

		totalBubble = makePill(120, 22);
		totalBubble.setPosition(FlxG.width - 12 - 120, TOOLBAR_Y + 2);
		totalBubble.color = FlxColor.WHITE;
		add(totalBubble);
		totalBubbleTxt = new FlxText(totalBubble.x, totalBubble.y + 3, 120, '', 14);
		totalBubbleTxt.setFormat(uiFont, 14, FlxColor.BLACK, CENTER);
		totalBubbleTxt.bold = true;
		totalBubbleTxt.scrollFactor.set();
		totalBubbleTxt.cameras = [camUI];
		add(totalBubbleTxt);
		playheadTop = curBubble;
	}

	function buildStageOverlay()
	{
		for (i in 0...4)
		{
			var dim:FlxSprite = makeRect(0, 0, 1, 1, FlxColor.BLACK, 0.55);
			dim.visible = false;
			dimRects.push(dim);
			add(dim);
		}
		for (i in 0...4)
		{
			var border:FlxSprite = makeRect(0, 0, 1, 1, 0xFFFFD84A, 1);
			rectBorders.push(border);
			add(border);
		}
		rectLabel = makeText(0, 0, 220, '', 12, false);
		rectLabel.setFormat(uiFont, 12, 0xFFFFD84A, LEFT, OUTLINE_FAST, FlxColor.BLACK);
		add(rectLabel);

		markerH = makeRect(0, 0, 26, 2, 0xFF42D4FF, 1);
		markerV = makeRect(0, 0, 2, 26, 0xFF42D4FF, 1);
		markerDot = makeRect(0, 0, 10, 10, 0xFF42D4FF, 1);
		markerH.visible = markerV.visible = markerDot.visible = false;
		add(markerH);
		add(markerV);
		add(markerDot);
	}

	// =================================================================== FONDO / ESTILO / FUENTE
	function buildBackgrounds()
	{
		bgImage = new FlxSprite();
		bgImage.scrollFactor.set();
		bgImage.antialiasing = true;
		bgImage.visible = false;
		add(bgImage);

		// fondo alterno: cuadros en movimiento (el mismo del menu principal de Shadow Crystal)
		var checkerSize:Int = 64;
		var patternSize:Int = checkerSize * 2;
		var checkerBitmap:BitmapData = new BitmapData(patternSize, patternSize, false, 0xFF777777);
		checkerBitmap.fillRect(new Rectangle(0, 0, checkerSize, checkerSize), 0xFF777777);
		checkerBitmap.fillRect(new Rectangle(checkerSize, 0, checkerSize, checkerSize), 0xFF999999);
		checkerBitmap.fillRect(new Rectangle(0, checkerSize, checkerSize, checkerSize), 0xFF999999);
		checkerBitmap.fillRect(new Rectangle(checkerSize, checkerSize, checkerSize, checkerSize), 0xFF777777);

		bgChecker = new FlxBackdrop(checkerBitmap, FlxAxes.XY, 0, 0);
		bgChecker.alpha = 0.22;
		bgChecker.velocity.set(35, 35);
		bgChecker.scrollFactor.set(0, 0);
		bgChecker.antialiasing = false;
		bgChecker.visible = false;
		add(bgChecker);

		if(saveData.data.bgImage != null) loadBgImage(saveData.data.bgImage);
	}

	function loadBgImage(path:String):Bool
	{
		#if sys
		try
		{
			if(path == null || !FileSystem.exists(path)) return false;
			var bmp:BitmapData = BitmapData.fromFile(path);
			if(bmp == null) return false;
			bgImage.loadGraphic(bmp);
			var sc:Float = Math.max(FlxG.width / bmp.width, FlxG.height / bmp.height);
			bgImage.scale.set(sc, sc);
			bgImage.updateHitbox();
			bgImage.screenCenter();
			bgImage.alpha = 0.7;
			return true;
		}
		catch(e:Dynamic)
		{
			trace('Camera Editor: could not load background image: $e');
		}
		#end
		return false;
	}

	function applyBackground()
	{
		var hasImage:Bool = (bgImage != null && bgImage.graphic != null && saveData.data.bgImage != null);
		if(bgMode == 'image' && !hasImage) bgMode = 'default';
		bgImage.visible = (bgMode == 'image');
		bgChecker.visible = (bgMode == 'checker');
		saveData.data.bgMode = bgMode;
	}

	function setBgMode(mode:String)
	{
		bgMode = mode;
		applyBackground();
		saveData.flush();
		if(mode == 'image' && !bgImage.visible) showOutput('Import an image first (Import image...)', true);
	}

	function importBgImage()
	{
		#if sys
		if(!fileDialog.completed) return;
		fileDialog.open('background.png', 'Select a background image', [new flash.net.FileFilter('Images', 'png;jpg;jpeg')], function()
		{
			try
			{
				var src:String = fileDialog.path;
				var ext:String = haxe.io.Path.extension(src).toLowerCase();
				if(ext.length < 1) ext = 'png';
				var dir:String = Paths.mods('camera-editor/');
				ensureDir(dir);
				var dest:String = dir + 'bg.' + ext;
				File.copy(src, dest);
				if(loadBgImage(dest))
				{
					saveData.data.bgImage = dest;
					setBgMode('image');
					showOutput('Background image loaded');
				}
				else showOutput('Could not read that image.', true);
			}
			catch(e:Dynamic)
			{
				showOutput('Error importing image: $e', true);
			}
		}, null, function() showOutput('Could not open that image.', true));
		#end
	}

	function applyRowMode(mode:Int)
	{
		rowMode = Std.int(FlxMath.bound(mode, 0, 2));
		saveData.data.rowMode = rowMode;
		ROW_H = [28, 40, 56][rowMode];
		VISIBLE_ROWS = Std.int(Math.min(MAX_ROWS, Math.max(2, Math.floor((FlxG.height - 8 - ROWS_Y) / ROW_H))));
		onLayersChanged();
		showOutput(['Compact', 'Normal', 'Large'][rowMode] + ' rows');
	}

	function setLayerColor(idx:Int, hex:String)
	{
		syncLayerArrays();
		if(idx < 0 || idx >= layers.length || layerColors[idx] == hex) return;
		var snap:String = snapshot();
		layerColors[idx] = hex;
		pushUndoSnapshot(snap);
		timelineDirty = true;
	}

	function toggleMuteLayer()
	{
		syncLayerArrays();
		var snap:String = snapshot();
		layerMuted[curLayer] = !layerMuted[curLayer];
		pushUndoSnapshot(snap);
		onLayersChanged();
		showOutput(layerMuted[curLayer] ? 'Layer muted: its events are ignored and not exported' : 'Layer unmuted');
	}

	function setTypeColor(type:String, hex:String)
	{
		if(hex.length != 6) return;
		CamEventType.setColor(type, CoolUtil.colorFromString(hex));
		if(saveData.data.typeColors == null) saveData.data.typeColors = {};
		Reflect.setField(saveData.data.typeColors, type, hex);
		timelineDirty = true;
	}

	function hexInput(group:FlxSpriteGroup, x:Float, y:Float, w:Int, initial:String, onSet:String->Void):PsychUIInputText
	{
		var input:PsychUIInputText = new PsychUIInputText(x, y, w, initial, 8);
		input.maxLength = 6;
		input.filterMode = ONLY_HEXADECIMAL;
		input.forceCase = UPPER_CASE;
		input.onChange = function(old:String, cur:String) { if(!uiSyncing) onSet(cur); };
		group.add(input);
		return input;
	}

	function addStyleTab()
	{
		var tab_group:FlxSpriteGroup = mainBox.getTab('Style').menu;

		tab_group.add(new FlxText(10, 6, 340, 'Timeline row height'));
		tab_group.add(new PsychUIButton(10, 24, 'Compact', function() applyRowMode(0), 100, 26));
		tab_group.add(new PsychUIButton(120, 24, 'Normal', function() applyRowMode(1), 100, 26));
		tab_group.add(new PsychUIButton(230, 24, 'Large', function() applyRowMode(2), 100, 26));

		tab_group.add(new FlxText(10, 60, 340, 'Event colors (hex, empty = default)'));
		var cur:Map<String, String> = [];
		var xs:Array<Float> = [10, 120, 230];
		var names:Array<String> = ['Focus', 'Zoom', 'Bop'];
		for (i in 0...3)
		{
			var type:String = CamEventType.ALL[i];
			tab_group.add(new FlxText(xs[i], 76, 100, names[i]));
			var col:String = '';
			if(saveData.data.typeColors != null && Reflect.field(saveData.data.typeColors, type) != null) col = Reflect.field(saveData.data.typeColors, type);
			hexInput(tab_group, xs[i], 92, 90, col, function(c:String) setTypeColor(type, c));
		}

		tab_group.add(new FlxText(10, 124, 340, 'Current layer'));
		layerColorInput = hexInput(tab_group, 10, 140, 90, '', function(c:String)
		{
			if(c.length == 6 || c.length == 0) setLayerColor(curLayer, c);
		});
		tab_group.add(new PsychUIButton(110, 138, 'Clear', function()
		{
			setLayerColor(curLayer, '');
			uiSyncing = true;
			layerColorInput.text = '';
			uiSyncing = false;
		}, 60, 26));
		muteLayerBtn = new PsychUIButton(180, 138, '  Mute layer', toggleMuteLayer, 150, 26);
		tab_group.add(muteLayerBtn);

		var namesBtn:PsychUIButton = null;
		namesBtn = new PsychUIButton(10, 176, showLayerLabels ? '  Layer names: ON' : '  Layer names: OFF', function()
		{
			showLayerLabels = !showLayerLabels;
			saveData.data.showLayerLabels = showLayerLabels;
			namesBtn.text.text = showLayerLabels ? '  Layer names: ON' : '  Layer names: OFF';
			timelineDirty = true;
		}, 160, 26);
		tab_group.add(namesBtn);
		var gridBtn:PsychUIButton = null;
		gridBtn = new PsychUIButton(180, 176, showGrid ? '  Grid lines: ON' : '  Grid lines: OFF', function()
		{
			showGrid = !showGrid;
			saveData.data.showGrid = showGrid;
			gridBtn.text.text = showGrid ? '  Grid lines: ON' : '  Grid lines: OFF';
			refreshViewButtons();
			timelineDirty = true;
		}, 150, 26);
		tab_group.add(gridBtn);

		tab_group.add(new FlxText(10, 214, 340, 'Background'));
		tab_group.add(new PsychUIButton(10, 232, 'Default', function() setBgMode('default'), 100, 26));
		tab_group.add(new PsychUIButton(120, 232, 'Checker', function() setBgMode('checker'), 100, 26));
		tab_group.add(new PsychUIButton(230, 232, 'Image', function() setBgMode('image'), 100, 26));
		tab_group.add(new PsychUIButton(10, 266, 'Import image...', importBgImage, 160, 26));
		tab_group.add(new PsychUIButton(180, 266, 'Remove image', function()
		{
			saveData.data.bgImage = null;
			bgImage.visible = false;
			if(bgMode == 'image') setBgMode('default');
			saveData.flush();
		}, 150, 26));
	}

	/** Aplica la fuente del quick-panel (FunkinOptions) a todo el texto del editor (menos los campos de entrada de Psych-UI). */
	function applyFontTo(basic:FlxBasic)
	{
		if(basic == null) return;
		if(Std.isOfType(basic, PsychUIInputText)) return;

		if(Std.isOfType(basic, FlxText))
		{
			var t:FlxText = cast basic;
			t.font = uiFont;
			return;
		}
		if(Std.isOfType(basic, PsychUIBox))
		{
			var box:PsychUIBox = cast basic;
			for (tab in box.tabs)
			{
				applyFontTo(tab);
				applyFontTo(tab.menu);
			}
		}
		if(Std.isOfType(basic, FlxTypedSpriteGroup))
		{
			var sg:FlxTypedSpriteGroup<FlxSprite> = cast basic;
			for (m in sg.members) applyFontTo(m);
		}
		else if(Std.isOfType(basic, FlxTypedGroup))
		{
			var g:FlxTypedGroup<FlxBasic> = cast basic;
			for (m in g.members) applyFontTo(m);
		}
	}

	// =================================================================== BOTONES TACTILES PROPIOS
	function paintTap(b:TapBtn)
	{
		if(palette == null) return;
		b.bg.color = (b.tint != 0) ? FlxColor.fromInt(b.tint) : (b.accent ? palette.accent : palette.btn);
		b.txt.color = (b.accent || b.tint != 0) ? FlxColor.WHITE : palette.text;
	}

	function setTapVisible(b:TapBtn, v:Bool)
	{
		b.visible = v;
		b.bg.visible = v;
		b.txt.visible = v;
	}

	function makeTap(x:Float, y:Float, w:Float, h:Float, label:String, cb:Void->Void, ?circle:Bool = false, ?accent:Bool = false, ?size:Int = 13, ?tint:Int = 0):TapBtn
	{
		var bgSpr:FlxSprite;
		if(circle)
		{
			bgSpr = new FlxSprite(x, y).makeGraphic(Std.int(w), Std.int(h), FlxColor.TRANSPARENT, true);
			FlxSpriteUtil.drawCircle(bgSpr, -1, -1, w / 2, FlxColor.WHITE);
			bgSpr.scrollFactor.set();
			bgSpr.cameras = [camUI];
		}
		else bgSpr = makeRect(x, y, w, h, FlxColor.WHITE, 1);
		add(bgSpr);

		var t:FlxText = new FlxText(x, y + (h - size - 4) / 2, w, label, size);
		t.font = uiFont;
		t.alignment = CENTER;
		t.scrollFactor.set();
		t.cameras = [camUI];
		add(t);

		var btn:TapBtn = {bg: bgSpr, txt: t, x: x, y: y, w: w, h: h, circle: circle, cb: cb, accent: accent, tint: tint, visible: true, hit: null, page: -1};
		tapButtons.push(btn);
		paintTap(btn);
		return btn;
	}

	/** Distancia al centro del boton si el toque cae dentro (con margen), o -1 si falla. */
	function tapDist(b:TapBtn, mx:Float, my:Float):Float
	{
		if(!b.visible) return -1;
		if(b.hit != null) return b.hit(mx, my) ? 0 : -1;

		var dx:Float = mx - (b.x + b.w / 2);
		var dy:Float = my - (b.y + b.h / 2);
		if(b.circle)
		{
			var r:Float = b.w / 2 + TAP_PAD;
			return (dx * dx + dy * dy <= r * r) ? Math.sqrt(dx * dx + dy * dy) : -1;
		}
		return (Math.abs(dx) <= b.w / 2 + TAP_PAD && Math.abs(dy) <= b.h / 2 + TAP_PAD) ? Math.sqrt(dx * dx + dy * dy) : -1;
	}

	function tapHit(b:TapBtn, mx:Float, my:Float):Bool
		return tapDist(b, mx, my) >= 0;

	function updateTaps(mx:Float, my:Float, overUI:Bool):Bool
	{
		if(pointerJustPressed() && !overUI)
		{
			pressedTap = null;
			// gana el boton cuyo centro queda mas cerca del toque
			var best:Float = 1e9;
			for (b in tapButtons)
			{
				var d:Float = tapDist(b, mx, my);
				if(d >= 0 && d < best) { best = d; pressedTap = b; }
			}
			if(pressedTap != null) pressedTap.bg.alpha = 0.6;
		}

		if(pressedTap == null) return false;

		if(pointerJustReleased() || !pointerPressed())
		{
			var b:TapBtn = pressedTap;
			pressedTap = null;
			b.bg.alpha = 1;
			if(tapHit(b, mx, my)) b.cb();
		}
		return true;
	}

	function showPanel(tab:String)
	{
		panelForced = true;
		mainBox.selectedName = tab;
	}

	function closePanel()
	{
		panelForced = false;
		selected = [];
		onSelectionChanged();
	}

	function updatePanels()
	{
		var showBox:Bool = (selected.length > 0 || panelForced);
		mainBox.visible = mainBox.active = showBox;
		if(wheelBg != null) wheelBg.visible = !showBox;
		if(wheelLines != null) wheelLines.visible = !showBox;
		for (b in wheelTaps) setTapVisible(b, !showBox && (b.page < 0 || b.page == wheelPage));
		setTapVisible(closeBoxBtn, showBox);
		for (b in chipTaps) setTapVisible(b, selected.length > 0 || multiSelect);
	}

	function jumpEvent(dir:Int)
	{
		var sorted:Array<CamEvent> = events.copy();
		sorted.sort(CamEvent.sortByTime);
		var t:Float = Conductor.songPosition;
		var target:Float = (dir > 0) ? songLength - 1 : 0;
		if(dir > 0)
		{
			for (e in sorted) if(e.time > t + 1) { target = e.time; break; }
		}
		else
		{
			var i:Int = sorted.length - 1;
			while(i >= 0) { if(sorted[i].time < t - 1) { target = sorted[i].time; break; } i--; }
		}
		if(playing) setPlaying(false);
		seekTo(target);
	}

	function askOpenChart()
	{
		if(unsaved) openSubState(new Prompt('There\'s unsaved progress,\nare you sure you want to leave?', openChartEditor));
		else openChartEditor();
	}

	function openMenu()
	{
		upperBox.isMinimized = false;
		upperBox.bg.visible = true;
	}

	function makePill(w:Int, h:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(w, h, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(spr, 0, 0, w, h, h, h, FlxColor.WHITE);
		spr.scrollFactor.set();
		spr.cameras = [camUI];
		return spr;
	}

	/** UI estilo editor de video: barra izquierda, rueda de herramientas a la derecha, acciones de la seleccion y tira de controles del timeline. */
	function buildVideoUI()
	{
		var W:Int = FlxG.width;

		// ---- barra izquierda
		leftBarBg = makeRect(0, 0, LEFT_W, STAGE_H, FlxColor.WHITE, 1);
		add(leftBarBg);
		var labels:Array<String> = ['<', 'Undo', 'Redo', 'Fit', 'Menu'];
		var funcs:Array<Void->Void> = [tryExit, undo, redo, function() setCameraView(!cameraViewMode), openMenu];
		var stepY:Float = (STAGE_H - 24 - 44) / (labels.length - 1);
		for (i in 0...labels.length)
		{
			var b:TapBtn = makeTap(6, 12 + i * stepY, LEFT_W - 12, 44, labels[i], funcs[i], false, false, (i == 0) ? 22 : 13);
			if(i == 3) viewButton = b;
		}

		// ---- rueda de herramientas (derecha): circulo negro con cruz blanca y 4 sectores con icono
		var pcx:Float = W - PANEL_W / 2 - 2;
		var area:Float = STAGE_H - 80;
		var pcy:Float = 4 + area / 2;
		var R:Float = Math.min(PANEL_W * 0.42, area * 0.48);
		var cr:Float = R * 0.27; // radio del boton central

		wheelBg = new FlxSprite(pcx - R, pcy - R).makeGraphic(Std.int(R * 2), Std.int(R * 2), FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawCircle(wheelBg, -1, -1, R, FlxColor.WHITE);
		wheelBg.color = FlxColor.BLACK;
		wheelBg.scrollFactor.set();
		wheelBg.cameras = [camUI];
		add(wheelBg);

		wheelLines = new FlxSprite(pcx - R, pcy - R).makeGraphic(Std.int(R * 2), Std.int(R * 2), FlxColor.TRANSPARENT, true);
		var ri:Float = cr * 1.2;
		var ro:Float = R * 0.97;
		var c45:Float = Math.cos(Math.PI / 4);
		for (sx in [-1, 1])
		{
			for (sy in [-1, 1])
			{
				FlxSpriteUtil.drawLine(wheelLines, R + sx * c45 * ri, R + sy * c45 * ri, R + sx * c45 * ro, R + sy * c45 * ro, {thickness: 5, color: FlxColor.WHITE});
			}
		}
		wheelLines.scrollFactor.set();
		wheelLines.cameras = [camUI];
		add(wheelLines);

		function sector(page:Int, idx:Int, label:String, icon:String, color:Int, cb:Void->Void)
		{
			var ang:Float = [-90, 0, 90, 180][idx] * Math.PI / 180;
			var mid:Float = R * 0.63;
			var ix:Float = pcx + Math.cos(ang) * mid;
			var iy:Float = pcy + Math.sin(ang) * mid;
			var isz:Int = Std.int(R * 0.42);

			var iconSpr:FlxSprite;
			if(icon != null)
			{
				iconSpr = new FlxSprite().loadGraphic(Paths.image('quick-panel/icons/' + icon));
				iconSpr.antialiasing = true;
				iconSpr.setGraphicSize(isz, isz);
				iconSpr.updateHitbox();
			}
			else
			{
				iconSpr = new FlxSprite().makeGraphic(isz, isz, FlxColor.TRANSPARENT, true);
				FlxSpriteUtil.drawCircle(iconSpr, -1, -1, isz * 0.42, FlxColor.fromInt(color));
			}
			iconSpr.scrollFactor.set();
			iconSpr.cameras = [camUI];
			iconSpr.setPosition(ix - iconSpr.width / 2, iy - iconSpr.height / 2 - 9);
			add(iconSpr);

			var lw:Float = (idx == 1 || idx == 3) ? R * 0.78 : R * 0.9;
			var t:FlxText = new FlxText(ix - lw / 2, iconSpr.y + iconSpr.height + 2, lw, label, 15);
			t.setFormat(QuickPanelButton.panelFont(), 15, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
			t.borderSize = 1;
			t.scrollFactor.set();
			t.cameras = [camUI];
			add(t);

			var hitF:Float->Float->Bool = function(mx:Float, my:Float):Bool
			{
				var dx:Float = mx - pcx;
				var dy:Float = my - pcy;
				var d2:Float = dx * dx + dy * dy;
				if(d2 > R * R || d2 < cr * cr * 1.2) return false;
				var a:Float = Math.atan2(dy, dx) * 180 / Math.PI; // 0 = derecha, 90 = abajo, -90 = arriba
				switch(idx)
				{
					case 0: return a >= -127 && a < -53;
					case 1: return a >= -37 && a < 37;
					case 2: return a >= 53 && a < 127;
					default: return a >= 143 || a < -143;
				}
			};

			var btn:TapBtn = {bg: iconSpr, txt: t, x: ix, y: iy, w: 0, h: 0, circle: false, cb: cb, accent: false, tint: 0xFFFFFFFF, visible: true, hit: hitF, page: page};
			tapButtons.push(btn);
			wheelTaps.push(btn);
			paintTap(btn);
		}

		// pagina 0: menu principal (igual que la mockup)
		sector(0, 0, 'charts', ICON_CHARTS, 0, askOpenChart);
		sector(0, 1, 'camera editor options', ICON_OPTIONS, 0, function() showPanel('Song'));
		sector(0, 2, 'back', ICON_BACK, 0, confirmExit);
		sector(0, 3, 'cam events', ICON_CAMERA, 0, function() wheelPage = 1);

		// pagina 1: anadir eventos de camara
		sector(1, 0, 'focus', null, 0xFF3D8BFF, function() { addEventAtPlayhead(CamEventType.FOCUS); wheelPage = 0; });
		sector(1, 1, 'zoom', null, 0xFF2FB962, function() { addEventAtPlayhead(CamEventType.ZOOM); wheelPage = 0; });
		sector(1, 2, 'bop', null, 0xFFE08A1E, function() { addEventAtPlayhead(CamEventType.BOP); wheelPage = 0; });
		sector(1, 3, 'back', ICON_BACK, 0, function() wheelPage = 0);

		var center:TapBtn = makeTap(pcx - cr, pcy - cr, cr * 2, cr * 2, 'Auto', autoGenerateFromSections, true, false, 14, 0xFF1A1A1A);
		center.txt.setFormat(QuickPanelButton.panelFont(), 14, FlxColor.WHITE, CENTER);
		wheelTaps.push(center);

		// ---- fila inferior del panel derecho: Song / Save / Play
		var rowY:Float = STAGE_H - 62;
		makeTap(W - PANEL_W + 10, rowY, 52, 52, 'Song', function() showPanel('Song'), true, false, 12);
		makeTap(W - 138, rowY, 52, 52, 'Save', function() saveLua(), true, false, 12);
		playButton = makeTap(W - 72, rowY, 56, 56, '>', togglePlayback, true, true, 20);

		// ---- boton para cerrar el panel de propiedades
		closeBoxBtn = makeTap(W - 36, 6, 28, 22, 'x', closePanel, false, true, 14);

		// ---- acciones de la seleccion (como en un editor de video)
		var chipY:Float = STAGE_H - 70;
		var cx:Float = stageX + 8;
		chipTaps.push(makeTap(cx, chipY, 84, 34, 'Delete', deleteSelected, false, false, 13, 0xFFC0392B)); cx += 90;
		chipTaps.push(makeTap(cx, chipY, 96, 34, 'Duplicate', duplicateSelected, false, false, 13)); cx += 102;
		chipTaps.push(makeTap(cx, chipY, 84, 34, 'Go to', function()
		{
			var ev:CamEvent = primarySelected();
			if(ev != null) { if(playing) setPlaying(false); seekTo(ev.time); }
		}, false, false, 13)); cx += 90;
		multiButton = makeTap(cx, chipY, 104, 34, 'Multi: OFF', function()
		{
			multiSelect = !multiSelect;
			multiButton.txt.text = multiSelect ? 'Multi: ON' : 'Multi: OFF';
		}, false, false, 13);
		chipTaps.push(multiButton);

		// ---- tira de controles del timeline (izquierda)
		var sy:Float = RULER_Y;
		var bh:Float = 38;
		snapButton = makeTap(6, sy, LEFT_W - 12, bh, '1/16', function()
		{
			snapIndex = (snapIndex + 1) % quantizations.length;
			saveData.data.snapIndex = snapIndex;
			refreshSnapButton();
		}, false, false, 13);
		sy += bh + 4;
		makeTap(6, sy, LEFT_W - 12, bh, 'Z+', function() zoomTimeline(1.25), false, false, 14); sy += bh + 4;
		makeTap(6, sy, LEFT_W - 12, bh, 'Z-', function() zoomTimeline(0.8), false, false, 14); sy += bh + 4;
		makeTap(6, sy, LEFT_W - 12, bh, '|<', function() jumpEvent(-1), false, false, 14); sy += bh + 4;
		makeTap(6, sy, LEFT_W - 12, bh, '>|', function() jumpEvent(1), false, false, 14);
	}

	function refreshSnapButton()
	{
		if(snapButton != null) snapButton.txt.text = '1/' + quantizations[snapIndex];
	}

	function refreshViewButtons()
	{
		if(viewButton != null) viewButton.txt.text = cameraViewMode ? 'Cam' : 'Free';
		for (key => btn in viewToggleButtons)
		{
			var on:Bool = false;
			var label:String = '';
			switch(key)
			{
				case 'cameraView': on = cameraViewMode; label = 'Camera View';
				case 'passepartout': on = showPassepartout; label = 'Passepartout';
				case 'grid': on = showGrid; label = 'Timeline Grid';
			}
			btn.text.text = '  $label: ' + (on ? 'ON' : 'OFF');
		}
	}

	function setCameraView(v:Bool)
	{
		if(cameraViewMode == v) return;
		cameraViewMode = v;
		if(!v)
		{
			viewCX = simX;
			viewCY = simY;
			viewZoom = (simZoom) * Math.min(stageW / FlxG.width, STAGE_H / FlxG.height);
		}
		saveData.data.cameraView = v;
		refreshViewButtons();
	}

	function resetFreeView()
	{
		charPoint(0, _tmpPoint);
		var bx:Float = _tmpPoint.x;
		var by:Float = _tmpPoint.y;
		charPoint(1, _tmpPoint);
		viewCX = (bx + _tmpPoint.x) / 2;
		viewCY = (by + _tmpPoint.y) / 2;
		viewZoom = 0.45;
	}

	// ----- conversiones de tiempo/posicion
	inline function timeToX(t:Float):Float
		return LABEL_W + (t - tlScroll) * pxPerMs;

	inline function xToTime(x:Float):Float
		return tlScroll + (x - LABEL_W) / pxPerMs;

	inline function rowY(layer:Int):Float
		return ROWS_Y + (layer - layerScroll) * ROW_H;

	function layerAtY(y:Float):Int
		return Std.int(FlxMath.bound(layerScroll + Math.floor((y - ROWS_Y) / ROW_H), 0, layers.length - 1));

	function zoomTimeline(factor:Float, ?anchorX:Null<Float>)
	{
		// el cabezal esta fijo, asi que el zoom siempre es alrededor del cabezal
		pxPerMs = FlxMath.bound(pxPerMs * factor, 0.01, 1.5);
		timelineDirty = true;
	}

	function visibleSpanMs():Float
		return (FlxG.width - 12 - LABEL_W) / pxPerMs;

	// =================================================================== TIMELINE REFRESH
	function refreshTimeline()
	{
		timelineDirty = false;
		var tw:Float = FlxG.width - 12 - LABEL_W;

		for (i in 0...rowBgs.length)
		{
			var layerIdx:Int = layerScroll + i;
			var exists:Bool = (i < VISIBLE_ROWS) && layerIdx < layers.length;
			rowBgs[i].visible = exists;
			rowLabels[i].visible = exists && showLayerLabels;
			rowAccents[i].visible = false;
			if(!exists) continue;

			var muted:Bool = isMuted(layerIdx);
			setRect(rowBgs[i], LABEL_W, ROWS_Y + i * ROW_H, tw, ROW_H - 2);
			rowBgs[i].color = (layerIdx % 2 == 0) ? palette.rowA : palette.rowB;
			rowBgs[i].alpha = muted ? 0.55 : 1;

			rowLabels[i].setPosition(LABEL_W + 12, ROWS_Y + i * ROW_H + 3);
			rowLabels[i].text = ((layerIdx == curLayer) ? '> ' : '') + layers[layerIdx] + (muted ? '  (muted)' : '');
			rowLabels[i].color = (layerIdx == curLayer) ? palette.accent : palette.text;
			rowLabels[i].bold = (layerIdx == curLayer);

			var lc:Null<FlxColor> = layerColorOf(layerIdx);
			if(lc != null)
			{
				rowAccents[i].visible = true;
				rowAccents[i].color = lc;
				setRect(rowAccents[i], LABEL_W, ROWS_Y + i * ROW_H, 5, ROW_H - 2);
			}
		}

		refreshRuler();
		refreshBlocks();
	}

	function refreshRuler()
	{
		var left:Float = LABEL_W;
		var right:Float = FlxG.width - 12;
		var tStart:Float = xToTime(left);
		var tEnd:Float = xToTime(right);
		var used:Int = 0;
		var usedTxt:Int = 0;
		var lastLabelX:Float = -999;

		for (i in 0...secTimes.length)
		{
			var sT:Float = secTimes[i];
			var crochet:Float = secCrochets[i];
			var beats:Int = Math.round(secBeats[i]);
			if(sT + beats * crochet < tStart) continue;
			if(sT > tEnd) break;

			for (b in 0...beats)
			{
				var t:Float = sT + b * crochet;
				var x:Float = timeToX(t);
				if(x < left || x > right) continue;

				var isMeasure:Bool = (b == 0);
				if(!isMeasure && crochet * pxPerMs < 7) continue;
				if(used >= MAX_TICKS) break;

				var tick:FlxSprite = tickSprites[used];
				tick.visible = true;
				tick.color = palette.tick;
				setRect(tick, x, RULER_Y + (isMeasure ? 2 : Std.int(RULER_H * 0.55)), 1, isMeasure ? RULER_H - 2 : Std.int(RULER_H * 0.45));

				var grid:FlxSprite = gridSprites[used];
				grid.visible = showGrid;
				grid.color = palette.tick;
				grid.alpha = isMeasure ? 0.35 : 0.14;
				setRect(grid, x, ROWS_Y, 1, VISIBLE_ROWS * ROW_H);
				used++;

				if(isMeasure && x - lastLabelX > 34 && usedTxt < tickTexts.length)
				{
					var txt:FlxText = tickTexts[usedTxt++];
					txt.visible = true;
					txt.text = Std.string(i);
					txt.color = palette.text;
					txt.x = x + 3;
					lastLabelX = x;
				}
			}
		}

		for (i in used...MAX_TICKS)
		{
			if(!tickSprites[i].visible && !gridSprites[i].visible) break;
			tickSprites[i].visible = false;
			gridSprites[i].visible = false;
		}
		for (i in usedTxt...tickTexts.length) tickTexts[i].visible = false;
	}

	function getBlockSprite(i:Int):FlxSprite
	{
		while(blockSprites.length <= i)
		{
			var outline:FlxSprite = makeRect(0, 0, 1, 1, FlxColor.WHITE, 1);
			var spr:FlxSprite = makeRect(0, 0, 1, 1, FlxColor.WHITE, 0.95);
			var lbl:FlxText = new FlxText(0, 0, 100, '', 10);
			lbl.setFormat(uiFont, 10, FlxColor.WHITE, LEFT, OUTLINE_FAST, FlxColor.BLACK);
			lbl.scrollFactor.set();
			lbl.cameras = [camUI];
			lbl.wordWrap = false;
			blockOutlines.push(outline);
			blockSprites.push(spr);
			blockLabels.push(lbl);
			add(outline);
			add(spr);
			add(lbl);
		}
		return blockSprites[i];
	}

	function refreshBlocks()
	{
		blocks = [];
		var used:Int = 0;
		var left:Float = LABEL_W;
		var right:Float = FlxG.width - 12;

		for (ev in events)
		{
			if(ev.layer < layerScroll || ev.layer >= layerScroll + VISIBLE_ROWS) continue;

			var stepMs:Float = stepMsAt(ev.time);
			var x:Float = timeToX(ev.time);
			var w:Float = ev.hasDuration() ? Math.max(8, ev.durationMs(stepMs) * pxPerMs) : 12;
			if(x + w < left || x > right) continue;

			var y:Float = rowY(ev.layer) + 3;
			var h:Float = ROW_H - 6;
			blocks.push({ev: ev, x: x, y: y, w: w, h: h});

			var cx0:Float = Math.max(x, left);
			var cx1:Float = Math.min(x + w, right);
			var spr:FlxSprite = getBlockSprite(used);
			var outline:FlxSprite = blockOutlines[used];
			var lbl:FlxText = blockLabels[used];
			var isSel:Bool = selected.contains(ev);

			var lcol:Null<FlxColor> = layerColorOf(ev.layer);
			var col:FlxColor = (lcol != null) ? lcol : CamEventType.color(ev.type);
			spr.color = isSel ? FlxColor.interpolate(col, FlxColor.WHITE, 0.4) : col;
			spr.alpha = isMuted(ev.layer) ? 0.4 : 0.95;
			setRect(spr, cx0, y, cx1 - cx0, h);
			spr.visible = true;

			outline.visible = isSel;
			if(isSel)
			{
				outline.color = FlxColor.WHITE;
				setRect(outline, cx0 - 2, y - 2, cx1 - cx0 + 4, h + 4);
			}

			lbl.visible = (cx1 - cx0) > 30;
			if(lbl.visible)
			{
				lbl.fieldWidth = cx1 - cx0 - 6;
				lbl.text = blockText(ev);
				lbl.setPosition(cx0 + 3, y + 5);
			}
			used++;
		}

		for (i in used...blockSprites.length)
		{
			if(!blockSprites[i].visible) break;
			blockSprites[i].visible = false;
			blockOutlines[i].visible = false;
			blockLabels[i].visible = false;
		}
	}

	function blockText(ev:CamEvent):String
	{
		switch(ev.type)
		{
			case 'FocusCamera':
				var who:String = (ev.char == 0) ? 'BF' : ((ev.char == 1) ? 'DAD' : ((ev.char == 2) ? 'GF' : 'POS'));
				return who;
			case 'ZoomCamera':
				return Std.string(FlxMath.roundDecimal(ev.zoom, 2)) + 'x';
			case 'SetCameraBop':
				return 'Bop ' + Std.string(FlxMath.roundDecimal(ev.intensity, 2));
		}
		return ev.type;
	}

	function blockAt(mx:Float, my:Float):CamBlock
	{
		var i:Int = blocks.length - 1;
		while(i >= 0)
		{
			var b:CamBlock = blocks[i];
			if(mx >= b.x && mx <= b.x + b.w && my >= b.y && my <= b.y + b.h) return b;
			i--;
		}
		return null;
	}

	// =================================================================== EVENT OPERATIONS
	function snapshot():String
		return Json.stringify({layers: layers, layerColors: layerColors, layerMuted: layerMuted, events: [for (e in events) e.toObject()]});

	function pushUndoSnapshot(snap:String)
	{
		undoStack.push(snap);
		while(undoStack.length > 80) undoStack.shift();
		redoStack = [];
		markDirty();
	}

	function restoreSnapshot(snap:String)
	{
		var data:Dynamic = Json.parse(snap);
		layers = [for (l in (data.layers : Array<Dynamic>)) Std.string(l)];
		layerColors = (data.layerColors != null) ? [for (c in (data.layerColors : Array<Dynamic>)) Std.string(c)] : [];
		layerMuted = (data.layerMuted != null) ? [for (m in (data.layerMuted : Array<Dynamic>)) (m == true)] : [];
		events = [];
		for (raw in (data.events : Array<Dynamic>))
		{
			var ev:CamEvent = CamEvent.fromObject(raw);
			if(ev != null) events.push(ev);
		}
		selected = [];
		curLayer = Std.int(FlxMath.bound(curLayer, 0, layers.length - 1));
		sortedDirty = true;
		onLayersChanged();
		onSelectionChanged();
	}

	function undo()
	{
		if(undoStack.length < 1)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
			return;
		}
		redoStack.push(snapshot());
		restoreSnapshot(undoStack.pop());
		markDirty();
		showOutput('Undo');
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
	}

	function redo()
	{
		if(redoStack.length < 1)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
			return;
		}
		undoStack.push(snapshot());
		restoreSnapshot(redoStack.pop());
		markDirty();
		showOutput('Redo');
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
	}

	function markDirty()
	{
		unsaved = true;
		sortedDirty = true;
		timelineDirty = true;
	}

	function defaultLayerFor(type:String):Int
	{
		var name:String = (type == CamEventType.FOCUS) ? 'Focus' : ((type == CamEventType.ZOOM) ? 'Zoom' : 'Bop');
		var idx:Int = layers.indexOf(name);
		return (idx >= 0) ? idx : curLayer;
	}

	function typeForLayer(layer:Int):String
	{
		var n:String = (layer >= 0 && layer < layers.length) ? layers[layer].toLowerCase() : '';
		if(n.indexOf('zoom') >= 0) return CamEventType.ZOOM;
		if(n.indexOf('bop') >= 0) return CamEventType.BOP;
		return CamEventType.FOCUS;
	}

	function addEventAtPlayhead(type:String, ?layerOverride:Int = -1)
	{
		var snap:String = snapshot();
		var t:Float = snapTime(Conductor.songPosition);
		var ev:CamEvent = new CamEvent(type, t, (layerOverride >= 0) ? layerOverride : defaultLayerFor(type));

		switch(type)
		{
			case 'FocusCamera':
				// por defecto: el personaje al que la camara esta mirando ahora
				ev.char = currentFocusChar();
			case 'ZoomCamera':
				ev.zoom = FlxMath.roundDecimal(simZoom, 3);
		}

		pushUndoSnapshot(snap);
		events.push(ev);
		selected = [ev];
		curLayer = ev.layer;
		layerScroll = Std.int(FlxMath.bound(curLayer, 0, Math.max(0, layers.length - VISIBLE_ROWS)));
		onSelectionChanged();
		showOutput('Added ${CamEventType.label(type)} at ${Std.int(t)} ms');
	}

	function currentFocusChar():Int
	{
		var sec:Int = sectionAt(Conductor.songPosition);
		var section:SwagSection = (SONG.notes != null) ? SONG.notes[sec] : null;
		if(section == null) return 0;
		if(section.gfSection == true && gf != null) return 2;
		return section.mustHitSection ? 0 : 1;
	}

	function deleteSelected()
	{
		if(selected.length < 1) return;
		var snap:String = snapshot();
		for (ev in selected) events.remove(ev);
		var n:Int = selected.length;
		selected = [];
		pushUndoSnapshot(snap);
		onSelectionChanged();
		showOutput('Deleted $n event(s)');
	}

	function copySelected()
	{
		if(selected.length < 1) return;
		clipboard = [for (ev in selected) ev.clone()];
		var minT:Float = Math.POSITIVE_INFINITY;
		for (ev in clipboard) minT = Math.min(minT, ev.time);
		for (ev in clipboard) ev.time -= minT;
		showOutput('Copied ${clipboard.length} event(s)');
	}

	function pasteClipboard()
	{
		if(clipboard.length < 1) return;
		var snap:String = snapshot();
		var base:Float = snapTime(Conductor.songPosition);
		selected = [];
		for (ev in clipboard)
		{
			var c:CamEvent = ev.clone();
			c.time = base + ev.time;
			c.layer = Std.int(FlxMath.bound(c.layer, 0, layers.length - 1));
			events.push(c);
			selected.push(c);
		}
		pushUndoSnapshot(snap);
		onSelectionChanged();
		showOutput('Pasted ${selected.length} event(s)');
	}

	function duplicateSelected()
	{
		if(selected.length < 1) return;
		var snap:String = snapshot();
		var minT:Float = Math.POSITIVE_INFINITY;
		var maxT:Float = Math.NEGATIVE_INFINITY;
		for (ev in selected)
		{
			minT = Math.min(minT, ev.time);
			maxT = Math.max(maxT, ev.time + ev.durationMs(stepMsAt(ev.time)));
		}
		var offset:Float = Math.max(snapStepMs(), maxT - minT);
		var newSel:Array<CamEvent> = [];
		for (ev in selected)
		{
			var c:CamEvent = ev.clone();
			c.time += offset;
			events.push(c);
			newSel.push(c);
		}
		selected = newSel;
		pushUndoSnapshot(snap);
		onSelectionChanged();
		showOutput('Duplicated ${selected.length} event(s)');
	}

	function selectAll()
	{
		selected = events.copy();
		onSelectionChanged();
	}

	function clearAllEvents()
	{
		var snap:String = snapshot();
		events = [];
		selected = [];
		pushUndoSnapshot(snap);
		onSelectionChanged();
		showOutput('All events deleted');
	}

	function autoGenerateFromSections()
	{
		var snap:String = snapshot();
		var layer:Int = layers.indexOf('Focus');
		if(layer < 0) layer = 0;

		var last:Int = -99;
		var added:Int = 0;
		if(SONG.notes != null)
		{
			for (i in 0...SONG.notes.length)
			{
				var section:SwagSection = SONG.notes[i];
				if(section == null) continue;
				var who:Int = (section.gfSection == true && gf != null) ? 2 : (section.mustHitSection ? 0 : 1);
				if(who == last) continue;
				last = who;

				var t:Float = secTimes[i];
				// no duplicar si ya hay un focus en ese mismo instante y capa
				var exists:Bool = false;
				for (e in events)
					if(e.type == CamEventType.FOCUS && e.layer == layer && Math.abs(e.time - t) < 1) exists = true;
				if(exists) continue;

				var ev:CamEvent = new CamEvent(CamEventType.FOCUS, t, layer);
				ev.char = who;
				events.push(ev);
				added++;
			}
		}
		if(added > 0) pushUndoSnapshot(snap);
		onSelectionChanged();
		showOutput(added > 0 ? 'Generated $added Focus Camera event(s) from the sections' : 'Nothing to generate (events already exist)');
	}

	function autoSortByType()
	{
		var snap:String = snapshot();
		var names:Array<String> = ['Focus', 'Zoom', 'Bop'];
		for (n in names) if(layers.indexOf(n) < 0) layers.push(n);
		for (ev in events)
		{
			var name:String = (ev.type == CamEventType.FOCUS) ? 'Focus' : ((ev.type == CamEventType.ZOOM) ? 'Zoom' : 'Bop');
			ev.layer = layers.indexOf(name);
		}
		pushUndoSnapshot(snap);
		onLayersChanged();
		showOutput('Events sorted into layers by type');
	}

	// ----- capas
	function addLayer()
	{
		var snap:String = snapshot();
		layers.push('Layer ' + (layers.length + 1));
		layerColors.push('');
		layerMuted.push(false);
		curLayer = layers.length - 1;
		pushUndoSnapshot(snap);
		layerScroll = Std.int(Math.max(0, layers.length - VISIBLE_ROWS));
		onLayersChanged();
	}

	function removeCurrentLayer()
	{
		if(layers.length <= 1)
		{
			showOutput('You need at least one layer.', true);
			return;
		}
		var doRemove:Void->Void = function()
		{
			var snap:String = snapshot();
			var target:Int = curLayer;
			// los eventos de esa capa se pasan a la capa anterior (o a la siguiente)
			var fallback:Int = (target > 0) ? target - 1 : 0;
			for (ev in events)
			{
				if(ev.layer == target) ev.layer = fallback;
				else if(ev.layer > target) ev.layer--;
			}
			syncLayerArrays();
			layers.splice(target, 1);
			layerColors.splice(target, 1);
			layerMuted.splice(target, 1);
			curLayer = Std.int(FlxMath.bound(target, 0, layers.length - 1));
			pushUndoSnapshot(snap);
			onLayersChanged();
			onSelectionChanged();
		}

		var hasEvents:Bool = false;
		for (ev in events) if(ev.layer == curLayer) hasEvents = true;
		if(hasEvents)
			openSubState(new Prompt('Delete layer "${layers[curLayer]}"?\nIts events move to the layer above.', doRemove));
		else doRemove();
	}

	function moveCurrentLayer(dir:Int)
	{
		var target:Int = curLayer + dir;
		if(target < 0 || target >= layers.length) return;
		var snap:String = snapshot();
		syncLayerArrays();
		var tmp:String = layers[curLayer];
		layers[curLayer] = layers[target];
		layers[target] = tmp;
		var tmpC:String = layerColors[curLayer];
		layerColors[curLayer] = layerColors[target];
		layerColors[target] = tmpC;
		var tmpM:Bool = layerMuted[curLayer];
		layerMuted[curLayer] = layerMuted[target];
		layerMuted[target] = tmpM;
		for (ev in events)
		{
			if(ev.layer == curLayer) ev.layer = target;
			else if(ev.layer == target) ev.layer = curLayer;
		}
		curLayer = target;
		pushUndoSnapshot(snap);
		onLayersChanged();
	}

	function renameCurrentLayer(name:String)
	{
		name = name.trim();
		if(name.length < 1) return;
		var snap:String = snapshot();
		layers[curLayer] = name;
		pushUndoSnapshot(snap);
		onLayersChanged();
	}

	function syncLayerArrays()
	{
		while(layerColors.length < layers.length) layerColors.push('');
		while(layerColors.length > layers.length) layerColors.pop();
		while(layerMuted.length < layers.length) layerMuted.push(false);
		while(layerMuted.length > layers.length) layerMuted.pop();
	}

	function isMuted(i:Int):Bool
		return i >= 0 && i < layerMuted.length && layerMuted[i];

	function layerColorOf(i:Int):Null<FlxColor>
	{
		if(i < 0 || i >= layerColors.length) return null;
		var c:String = layerColors[i];
		return (c != null && c.length == 6) ? CoolUtil.colorFromString(c) : null;
	}

	function onLayersChanged()
	{
		syncLayerArrays();
		curLayer = Std.int(FlxMath.bound(curLayer, 0, layers.length - 1));
		layerScroll = Std.int(FlxMath.bound(layerScroll, 0, Math.max(0, layers.length - VISIBLE_ROWS)));
		for (ev in events) ev.layer = Std.int(FlxMath.bound(ev.layer, 0, layers.length - 1));
		if(layerDD != null)
		{
			layerDD.list = layers.copy();
			layerDD.selectedIndex = curLayer;
		}
		if(layerNameInput != null) layerNameInput.text = layers[curLayer];
		uiSyncing = true;
		if(layerColorInput != null) layerColorInput.text = layerColors[curLayer];
		uiSyncing = false;
		if(muteLayerBtn != null) muteLayerBtn.text.text = isMuted(curLayer) ? '  Unmute layer' : '  Mute layer';
		if(evLayerStepper != null) evLayerStepper.max = layers.length;
		sortedDirty = true;
		timelineDirty = true;
	}

	// =================================================================== EVENT PANEL
	function widgetLabel(group:FlxSpriteGroup, list:Array<FlxSprite>, x:Float, y:Float, text:String)
	{
		var txt:FlxText = new FlxText(x, y, 150, text);
		group.add(txt);
		list.push(txt);
	}

	function addEventTab()
	{
		var tab_group:FlxSpriteGroup = mainBox.getTab('Event').menu;

		evInfoText = new FlxText(10, 8, 340, '', 12);
		tab_group.add(evInfoText);

		// ----- comunes
		widgetLabel(tab_group, commonWidgets, 10, 34, 'Time (ms):');
		evTimeStepper = new PsychUINumericStepper(10, 50, 10, 0, 0, 99999999, 1, 90);
		evTimeStepper.onValueChange = function()
		{
			editSelectedAny(function(ev:CamEvent):Bool
			{
				if(ev.time == evTimeStepper.value) return false;
				ev.time = evTimeStepper.value;
				return true;
			});
		};
		tab_group.add(evTimeStepper);
		commonWidgets.push(evTimeStepper);

		widgetLabel(tab_group, commonWidgets, 170, 34, 'Layer (1-based):');
		evLayerStepper = new PsychUINumericStepper(170, 50, 1, 1, 1, layers.length, 0, 60);
		evLayerStepper.onValueChange = function()
		{
			editSelectedAny(function(ev:CamEvent):Bool
			{
				var l:Int = Std.int(evLayerStepper.value) - 1;
				if(ev.layer == l) return false;
				ev.layer = l;
				return true;
			});
		};
		tab_group.add(evLayerStepper);
		commonWidgets.push(evLayerStepper);

		// ----- Focus Camera
		widgetLabel(tab_group, focusWidgets, 10, 84, 'Target:');
		focusXStepper = new PsychUINumericStepper(10, 150, 5, 0, -99999, 99999, 1, 90);
		focusYStepper = new PsychUINumericStepper(170, 150, 5, 0, -99999, 99999, 1, 90);
		focusDurStepper = new PsychUINumericStepper(10, 210, 0.5, 4, 0, 256, 2, 90);
		focusXStepper.onValueChange = function() editSelected(CamEventType.FOCUS, function(ev:CamEvent):Bool return setFloat(ev, 'x', focusXStepper.value));
		focusYStepper.onValueChange = function() editSelected(CamEventType.FOCUS, function(ev:CamEvent):Bool return setFloat(ev, 'y', focusYStepper.value));
		focusDurStepper.onValueChange = function() editSelected(CamEventType.FOCUS, function(ev:CamEvent):Bool return setFloat(ev, 'duration', focusDurStepper.value));
		widgetLabel(tab_group, focusWidgets, 10, 134, 'X (offset / position):');
		widgetLabel(tab_group, focusWidgets, 170, 134, 'Y (offset / position):');
		widgetLabel(tab_group, focusWidgets, 10, 194, 'Duration (steps):');
		widgetLabel(tab_group, focusWidgets, 170, 194, 'Ease:');
		focusWidgets.push(focusXStepper);
		focusWidgets.push(focusYStepper);
		focusWidgets.push(focusDurStepper);

		// ----- Zoom Camera
		widgetLabel(tab_group, zoomWidgets, 10, 84, 'Zoom:');
		zoomStepper = new PsychUINumericStepper(10, 100, 0.05, 1, 0.05, 10, 3, 90);
		zoomStepper.onValueChange = function() editSelected(CamEventType.ZOOM, function(ev:CamEvent):Bool return setFloat(ev, 'zoom', zoomStepper.value));
		zoomDurStepper = new PsychUINumericStepper(10, 160, 0.5, 4, 0, 256, 2, 90);
		zoomDurStepper.onValueChange = function() editSelected(CamEventType.ZOOM, function(ev:CamEvent):Bool return setFloat(ev, 'duration', zoomDurStepper.value));
		widgetLabel(tab_group, zoomWidgets, 170, 84, 'Mode:');
		widgetLabel(tab_group, zoomWidgets, 10, 144, 'Duration (steps):');
		widgetLabel(tab_group, zoomWidgets, 170, 144, 'Ease:');
		zoomWidgets.push(zoomStepper);
		zoomWidgets.push(zoomDurStepper);

		// ----- Set Camera Bop
		widgetLabel(tab_group, bopWidgets, 10, 84, 'Bop intensity:');
		bopStepper = new PsychUINumericStepper(10, 100, 0.1, 1, 0, 10, 2, 90);
		bopStepper.onValueChange = function() editSelected(CamEventType.BOP, function(ev:CamEvent):Bool return setFloat(ev, 'intensity', bopStepper.value));
		bopWidgets.push(bopStepper);
		var tip:FlxText = new FlxText(10, 135, 330, 'Multiplies the camera zoom pulse that the game does on every 4th beat.\n(1 = normal, 0 = no bop)');
		tab_group.add(tip);
		bopWidgets.push(tip);
		tab_group.add(bopStepper);

		tab_group.add(focusXStepper);
		tab_group.add(focusYStepper);
		tab_group.add(focusDurStepper);
		tab_group.add(zoomStepper);
		tab_group.add(zoomDurStepper);

		// dropdowns se crean al final para que se dibujen encima de los demas widgets
		focusTargetDD = new PsychUIDropDownMenu(10, 100, CamEvent.FOCUS_TARGETS, function(idx:Int, label:String)
		{
			var who:Int = (idx == 3) ? -1 : idx;
			editSelected(CamEventType.FOCUS, function(ev:CamEvent):Bool
			{
				if(ev.char == who) return false;
				// al cambiar a "Position" conservamos el punto al que apunta la camara ahora mismo
				if(who < 0 && ev.char >= 0)
				{
					eventTarget(ev, _tmpPoint);
					ev.x = Math.round(_tmpPoint.x);
					ev.y = Math.round(_tmpPoint.y);
				}
				else if(who >= 0 && ev.char < 0)
				{
					ev.x = 0;
					ev.y = 0;
				}
				ev.char = who;
				return true;
			});
			refreshEventPanel();
		}, 150);
		focusEaseDD = new PsychUIDropDownMenu(170, 210, CamEvent.EASES, function(idx:Int, label:String)
		{
			editSelected(CamEventType.FOCUS, function(ev:CamEvent):Bool
			{
				if(ev.ease == label) return false;
				ev.ease = label;
				return true;
			});
			refreshEventPanel();
		}, 150);
		zoomModeDD = new PsychUIDropDownMenu(170, 100, ['direct', 'stage'], function(idx:Int, label:String)
		{
			editSelected(CamEventType.ZOOM, function(ev:CamEvent):Bool
			{
				if(ev.mode == label) return false;
				ev.mode = label;
				return true;
			});
		}, 110);
		zoomEaseDD = new PsychUIDropDownMenu(170, 160, CamEvent.ZOOM_EASES, function(idx:Int, label:String)
		{
			editSelected(CamEventType.ZOOM, function(ev:CamEvent):Bool
			{
				if(ev.ease == label) return false;
				ev.ease = label;
				return true;
			});
			refreshEventPanel();
		}, 150);
		focusWidgets.push(focusTargetDD);
		focusWidgets.push(focusEaseDD);
		zoomWidgets.push(zoomModeDD);
		zoomWidgets.push(zoomEaseDD);

		var help:FlxText = new FlxText(10, 262, 340,
			'Tap an event to edit it. Drag the timeline to move the playhead.\n' +
			'Pinch = zoom. Two fingers = scrub / pan the view.');
		help.size = 11;
		tab_group.add(help);

		tab_group.add(focusTargetDD);
		tab_group.add(focusEaseDD);
		tab_group.add(zoomModeDD);
		tab_group.add(zoomEaseDD);
	}

	inline function setFloat(ev:CamEvent, field:String, value:Float):Bool
	{
		var old:Float = Reflect.field(ev, field);
		if(old == value) return false;
		Reflect.setField(ev, field, value);
		return true;
	}

	function primarySelected():CamEvent
		return (selected.length > 0) ? selected[0] : null;

	/** Aplica un cambio a todos los eventos seleccionados de un tipo (igual que el panel de V-Slice). */
	function editSelected(type:String, apply:CamEvent->Bool)
	{
		if(selected.length < 1) return;
		var snap:String = snapshot();
		var changed:Bool = false;
		for (ev in selected)
			if(ev.type == type && apply(ev)) changed = true;

		if(changed)
		{
			pushUndoSnapshot(snap);
			selectionDataChanged();
		}
	}

	function editSelectedAny(apply:CamEvent->Bool)
	{
		if(selected.length < 1) return;
		var snap:String = snapshot();
		var changed:Bool = false;
		for (ev in selected)
			if(apply(ev)) changed = true;

		if(changed)
		{
			pushUndoSnapshot(snap);
			selectionDataChanged();
		}
	}

	function selectionDataChanged()
	{
		sortedDirty = true;
		timelineDirty = true;
	}

	function setGroupVisible(list:Array<FlxSprite>, vis:Bool)
	{
		for (w in list)
		{
			w.visible = vis;
			w.active = vis;
		}
	}

	function onSelectionChanged()
	{
		timelineDirty = true;
		refreshEventPanel();
	}

	function refreshEventPanel()
	{
		if(evInfoText == null) return;
		var ev:CamEvent = primarySelected();

		setGroupVisible(commonWidgets, ev != null);
		setGroupVisible(focusWidgets, ev != null && ev.type == CamEventType.FOCUS);
		setGroupVisible(zoomWidgets, ev != null && ev.type == CamEventType.ZOOM);
		setGroupVisible(bopWidgets, ev != null && ev.type == CamEventType.BOP);

		if(ev == null)
		{
			evInfoText.text = 'No event selected.\nTap an event on the timeline, or add one from the tool wheel.';
			return;
		}

		evInfoText.text = CamEventType.label(ev.type) + ((selected.length > 1) ? '  (+${selected.length - 1} more selected)' : '');
		evTimeStepper.value = ev.time;
		evLayerStepper.max = layers.length;
		evLayerStepper.value = ev.layer + 1;

		switch(ev.type)
		{
			case 'FocusCamera':
				focusTargetDD.selectedIndex = (ev.char < 0) ? 3 : ev.char;
				focusXStepper.value = ev.x;
				focusYStepper.value = ev.y;
				focusDurStepper.value = ev.duration;
				focusEaseDD.selectedLabel = ev.ease;
				var showDur:Bool = ev.hasDuration();
				focusDurStepper.visible = focusDurStepper.active = showDur;
			case 'ZoomCamera':
				zoomStepper.value = ev.zoom;
				zoomModeDD.selectedLabel = ev.mode;
				zoomDurStepper.value = ev.duration;
				zoomEaseDD.selectedLabel = ev.ease;
				var showDur:Bool = ev.hasDuration();
				zoomDurStepper.visible = zoomDurStepper.active = showDur;
			case 'SetCameraBop':
				bopStepper.value = ev.intensity;
		}
	}

	// =================================================================== LAYERS / SONG TABS
	function addLayersTab()
	{
		var tab_group:FlxSpriteGroup = mainBox.getTab('Layers').menu;

		tab_group.add(new FlxText(10, 8, 340, 'Layers keep overlapping events apart (like V-Slice).'));

		layerDD = new PsychUIDropDownMenu(10, 40, layers.copy(), function(idx:Int, label:String)
		{
			curLayer = idx;
			layerNameInput.text = layers[curLayer];
			layerScroll = Std.int(FlxMath.bound(Math.min(layerScroll, curLayer), 0, Math.max(0, layers.length - VISIBLE_ROWS)));
			if(curLayer >= layerScroll + VISIBLE_ROWS) layerScroll = curLayer - VISIBLE_ROWS + 1;
			timelineDirty = true;
		}, 200);
		layerDD.selectedIndex = 0;

		layerNameInput = new PsychUIInputText(10, 85, 200, layers[0], 8);
		tab_group.add(new FlxText(10, 70, 200, 'Rename current layer:'));
		tab_group.add(layerNameInput);
		tab_group.add(new PsychUIButton(220, 84, 'Rename', function() renameCurrentLayer(layerNameInput.text), 80));

		var y:Float = 120;
		tab_group.add(new PsychUIButton(10, y, 'Add Layer', addLayer, 100));
		var btn:PsychUIButton = new PsychUIButton(120, y, 'Delete Layer', removeCurrentLayer, 100);
		btn.normalStyle.bgColor = FlxColor.RED;
		btn.normalStyle.textColor = FlxColor.WHITE;
		tab_group.add(btn);
		y += 30;
		tab_group.add(new PsychUIButton(10, y, 'Move Up', function() moveCurrentLayer(-1), 100));
		tab_group.add(new PsychUIButton(120, y, 'Move Down', function() moveCurrentLayer(1), 100));
		y += 40;
		tab_group.add(new PsychUIButton(10, y, 'Auto-sort by Type', autoSortByType, 210));
		y += 30;
		tab_group.add(new PsychUIButton(10, y, 'Generate Focus from Sections', autoGenerateFromSections, 210));
		y += 30;
		tab_group.add(new PsychUIButton(10, y, 'Import Camera Events from Chart', importFromChartEvents, 210));

		tab_group.add(new FlxText(10, y + 38, 340, 'Tip: "Generate Focus" adds a Focus Camera event on every section where the camera target changes (BF / Opponent / GF).'));

		tab_group.add(layerDD);
	}

	function addSongTab()
	{
		var tab_group:FlxSpriteGroup = mainBox.getTab('Song').menu;

		songInfoText = new FlxText(10, 8, 340, '', 12);
		tab_group.add(songInfoText);

		songNameInput = new PsychUIInputText(10, 100, 170, SONG.song, 8);
		diffInput = new PsychUIInputText(190, 100, 100, '', 8);
		tab_group.add(new FlxText(10, 85, 170, 'Song name:'));
		tab_group.add(new FlxText(190, 85, 120, 'Difficulty (empty = default):'));
		tab_group.add(songNameInput);
		tab_group.add(diffInput);
		tab_group.add(new PsychUIButton(10, 130, 'Load Chart', loadChartFromInputs, 100));
		tab_group.add(new PsychUIButton(120, 130, 'Reload Stage', function() { buildStage(); resetFreeView(); showOutput('Stage reloaded'); }, 100));

		playbackSlider = new PsychUISlider(50, 190, function(v:Float)
		{
			playbackRate = v;
			setPitch();
		}, 1, 0.25, 2.0, 220);
		playbackSlider.label = 'Playback Rate';
		tab_group.add(playbackSlider);

		instVolStepper = new PsychUINumericStepper(10, 250, 0.1, 0.6, 0, 1, 1);
		instVolStepper.onValueChange = updateAudioVolume;
		voicesVolStepper = new PsychUINumericStepper(130, 250, 0.1, 1, 0, 1, 1);
		voicesVolStepper.onValueChange = updateAudioVolume;
		tab_group.add(new FlxText(10, 235, 100, 'Inst. volume:'));
		tab_group.add(new FlxText(130, 235, 100, 'Vocals volume:'));
		tab_group.add(instVolStepper);
		tab_group.add(voicesVolStepper);

		tab_group.add(new FlxText(10, 285, 340, 'The Lua file is exported to:'));
		var pathText:FlxText = new FlxText(10, 300, 340, '', 11);
		pathText.ID = 77;
		tab_group.add(pathText);
		refreshSongInfo(pathText);
	}

	function refreshSongInfo(?pathText:FlxText)
	{
		if(songInfoText == null) return;
		songInfoText.text = 'Song: ${SONG.song}\nStage: ${SONG.stage}   BPM: ${SONG.bpm}\nBF: ${SONG.player1}   Opp: ${SONG.player2}   GF: ${SONG.gfVersion}';
		if(pathText == null)
		{
			for (m in mainBox.getTab('Song').menu.members)
			{
				if(m != null && m.ID == 77 && Std.isOfType(m, FlxText)) pathText = cast m;
			}
		}
		if(pathText != null) pathText.text = getLuaPath();
	}

	function loadChartFromInputs()
	{
		var name:String = songNameInput.text.trim();
		if(name.length < 1) return;

		try
		{
			var formatted:String = Paths.formatToSongPath(name);
			var diff:String = Paths.formatToSongPath(diffInput.text.trim());
			var file:String = formatted + (diff.length > 0 ? '-' + diff : '');
			Song.loadFromJson(file, formatted);
			SONG = PlayState.SONG;
			events = [];
			layers = ['Focus', 'Zoom', 'Bop'];
				layerColors = ['', '', ''];
				layerMuted = [false, false, false];
			selected = [];
			undoStack = [];
			redoStack = [];
			curLayer = 0;
			unsaved = false;
			prepareSong();
			buildStage();
			resetFreeView();
			loadMusic();
			loadFromSongFolder(false);
			onLayersChanged();
			onSelectionChanged();
			refreshSongInfo();
			seekTo(0);
			showOutput('Loaded chart: ${SONG.song}');
		}
		catch(e:Dynamic)
		{
			showOutput('Error loading chart "$name": $e', true);
		}
	}

	// =================================================================== FILE / EDIT / VIEW MENUS
	function menuButton(tab_group:FlxSpriteGroup, x:Float, y:Float, w:Int, label:String, cb:Void->Void):PsychUIButton
	{
		var btn:PsychUIButton = new PsychUIButton(x, y, '  ' + label, function()
		{
			upperBox.isMinimized = true;
			upperBox.bg.visible = false;
			cb();
		}, w, MENU_H);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
		return btn;
	}

	function addFileTab()
	{
		var tab = upperBox.getTab('File');
		var tab_group = tab.menu;
		var btnX = tab.x - upperBox.x;
		var btnY = 1;
		var btnWid = 290;

		menuButton(tab_group, btnX, btnY, btnWid, 'New (clear events)', function()
		{
			var func:Void->Void = function()
			{
				var snap:String = snapshot();
				events = [];
				selected = [];
				layers = ['Focus', 'Zoom', 'Bop'];
				layerColors = ['', '', ''];
				layerMuted = [false, false, false];
				pushUndoSnapshot(snap);
				onLayersChanged();
				onSelectionChanged();
				unsaved = false;
			};
			if(unsaved) openSubState(new Prompt('Start over?\nUnsaved changes will be lost.', func));
			else func();
		});

		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Save (Export Lua)', saveLua);

		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Save As...', function()
		{
			if(!fileDialog.completed) return;
			fileDialog.save(CameraEditorLua.FILE_NAME, buildLua(), function()
			{
				showOutput('Lua saved to: ${fileDialog.path}');
			}, null, function() showOutput('Error saving Lua!', true));
		});

		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Open Lua...', function()
		{
			if(!fileDialog.completed) return;
			fileDialog.open(CameraEditorLua.FILE_NAME, 'Open Camera Events Lua', [new flash.net.FileFilter('Lua', 'lua')], function()
			{
				if(!loadLuaText(fileDialog.data))
					showOutput('That Lua has no Camera Editor data.', true);
				else
					showOutput('Loaded ${events.length} event(s) from: ${fileDialog.path}');
			}, null, function() showOutput('Error opening Lua!', true));
		});

		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Reload from Song Folder', function() loadFromSongFolder(true));

		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Import Events from Chart', importFromChartEvents);

		btnY += MENU_H + 8;
		menuButton(tab_group, btnX, btnY, btnWid, 'Playtest (Enter)', playtest);

		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Open Chart Editor', function()
		{
			var func:Void->Void = function() openChartEditor();
			if(unsaved) openSubState(new Prompt('There\'s unsaved progress,\nare you sure you want to leave?', func));
			else func();
		});

		btnY += MENU_H + 2;
		var exitBtn:PsychUIButton = menuButton(tab_group, btnX, btnY, btnWid, 'Exit', tryExit);
		exitBtn.normalStyle.bgColor = FlxColor.RED;
		exitBtn.normalStyle.textColor = FlxColor.WHITE;
	}

	function addEditTab()
	{
		var tab = upperBox.getTab('Edit');
		var tab_group = tab.menu;
		var btnX = tab.x - upperBox.x;
		var btnY = 1;
		var btnWid = 290;

		menuButton(tab_group, btnX, btnY, btnWid, 'Undo', undo);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Redo', redo);
		btnY += MENU_H + 8;
		menuButton(tab_group, btnX, btnY, btnWid, 'Select All', selectAll);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Deselect All', function() { selected = []; onSelectionChanged(); });
		btnY += MENU_H + 8;
		menuButton(tab_group, btnX, btnY, btnWid, 'Copy', copySelected);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Paste', pasteClipboard);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Duplicate', duplicateSelected);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Delete Selection', deleteSelected);
		btnY += MENU_H + 8;
		menuButton(tab_group, btnX, btnY, btnWid, 'Generate Focus from Sections', autoGenerateFromSections);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Auto-sort Layers by Type', autoSortByType);
		btnY += MENU_H + 8;
		var clearBtn:PsychUIButton = menuButton(tab_group, btnX, btnY, btnWid, 'Clear All Events', function()
		{
			openSubState(new Prompt('Delete ALL camera events?', clearAllEvents));
		});
		clearBtn.normalStyle.bgColor = FlxColor.RED;
		clearBtn.normalStyle.textColor = FlxColor.WHITE;
	}

	function addViewTab()
	{
		var tab = upperBox.getTab('View');
		var tab_group = tab.menu;
		var btnX = tab.x - upperBox.x;
		var btnY = 1;
		var btnWid = 290;

		menuButton(tab_group, btnX, btnY, btnWid, 'Theme...', openThemePrompt);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Style / Background...', function() showPanel('Style'));

		btnY += MENU_H + 8;
		var keys:Array<String> = ['cameraView', 'passepartout', 'grid'];
		for (key in keys)
		{
			var btn:PsychUIButton = new PsychUIButton(btnX, btnY, '', function()
			{
				switch(key)
				{
					case 'cameraView': setCameraView(!cameraViewMode);
					case 'passepartout': showPassepartout = !showPassepartout; saveData.data.passepartout = showPassepartout;
					case 'grid': showGrid = !showGrid; saveData.data.showGrid = showGrid; timelineDirty = true;
					case 'follow': followPlayhead = !followPlayhead; saveData.data.followPlayhead = followPlayhead;
				}
				refreshViewButtons();
			}, btnWid, MENU_H);
			btn.text.alignment = LEFT;
			tab_group.add(btn);
			viewToggleButtons.set(key, btn);
			btnY += MENU_H + 2;
		}

		btnY += 5;
		menuButton(tab_group, btnX, btnY, btnWid, 'Reset Free View', resetFreeView);
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Reset Timeline Zoom', function() { pxPerMs = 0.1; timelineDirty = true; });
		btnY += MENU_H + 2;
		menuButton(tab_group, btnX, btnY, btnWid, 'Reset UI Boxes', function()
		{
			mainBox.setPosition(mainBoxPosition.x, mainBoxPosition.y);
			UIEvent(PsychUIBox.DROP_EVENT, mainBox);
		});
	}

	function openThemePrompt()
	{
		if(!fileDialog.completed) return;
		openSubState(new BasePrompt(560, 300, 'Camera Editor Theme', function(state:BasePrompt)
		{
			var btn:PsychUIButton = new PsychUIButton(state.bg.x + state.bg.width - 40, state.bg.y, 'X', state.close, 40);
			btn.cameras = state.cameras;
			state.add(btn);

			var y1:Float = state.bg.y + 70;
			var names:Array<String> = ['Freeplay', 'Default', 'Light', 'Dark', 'V-Slice'];
			var themes:Array<CameraEditorTheme> = [FREEPLAY, DEFAULT, LIGHT, DARK, VSLICE];
			for (i in 0...names.length)
			{
				var themeToApply:CameraEditorTheme = themes[i];
				var b:PsychUIButton = new PsychUIButton(0, y1, names[i], function() changeTheme(themeToApply), 90);
				b.screenCenter(X);
				b.x += (i - 2) * 100;
				b.cameras = state.cameras;
				state.add(b);
			}

			var y2:Float = y1 + 48;
			var customBtn:PsychUIButton = new PsychUIButton(0, y2, 'Use Custom', function() changeTheme(CUSTOM), 120);
			customBtn.screenCenter(X);
			customBtn.cameras = state.cameras;
			state.add(customBtn);

			var y3:Float = y2 + 70;
			function colorInput(offsetX:Float, label:String, initial:String, onSet:String->Void)
			{
				var input:PsychUIInputText = new PsychUIInputText(0, y3, 80, initial, 10);
				input.maxLength = 6;
				input.filterMode = ONLY_HEXADECIMAL;
				input.forceCase = UPPER_CASE;
				input.screenCenter(X);
				input.x += offsetX;
				input.cameras = state.cameras;
				input.onChange = function(old:String, cur:String)
				{
					onSet(cur);
					changeTheme(CUSTOM);
				};
				var txt:FlxText = new FlxText(input.x, input.y - 15, 120, label);
				txt.cameras = state.cameras;
				state.add(txt);
				state.add(input);
			}

			colorInput(-150, 'Background:', saveData.data.customBgColor, function(c:String) saveData.data.customBgColor = c);
			colorInput(-50, 'Row 1:', saveData.data.customRowColors[0], function(c:String) saveData.data.customRowColors[0] = c);
			colorInput(50, 'Row 2:', saveData.data.customRowColors[1], function(c:String) saveData.data.customRowColors[1] = c);
			colorInput(150, 'Accent:', saveData.data.customAccentColor, function(c:String) saveData.data.customAccentColor = c);
		}));
	}

	// =================================================================== LUA IMPORT / EXPORT
	function ensureDir(path:String)
	{
		#if sys
		var parts:Array<String> = path.replace('\\', '/').split('/');
		var cur:String = '';
		for (i in 0...parts.length)
		{
			if(parts[i].length < 1)
			{
				if(i == 0) cur = '/';
				continue;
			}
			cur += (cur.length > 0 && !cur.endsWith('/') ? '/' : '') + parts[i];
			if(parts[i] == '.' || parts[i] == '..' || (parts[i].endsWith(':') && i == 0)) continue;
			if(!FileSystem.exists(cur)) FileSystem.createDirectory(cur);
		}
		#end
	}

	/** Carpeta `data/<cancion>/` de la cancion que se esta editando (la misma que PlayState escanea en busca de scripts). */
	function getSongDataFolder():String
	{
		var songPath:String = Paths.formatToSongPath(SONG.song);
		var folder:String = null;

		if(Song.chartPath != null)
		{
			var cp:String = Song.chartPath.replace('\\', '/');
			var idx:Int = cp.lastIndexOf('/data/');
			if(idx >= 0) folder = cp.substr(0, idx + 6) + songPath + '/';
		}

		if(folder == null)
		{
			#if MODS_ALLOWED
			if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
				folder = Paths.mods(Mods.currentModDirectory + '/data/' + songPath + '/');
			else
				folder = Paths.mods('data/' + songPath + '/');
			#else
			folder = Paths.getSharedPath('data/' + songPath + '/');
			#end
		}
		return folder;
	}

	function getLuaPath():String
		return getSongDataFolder() + CameraEditorLua.FILE_NAME;

	function buildLua():String
		return CameraEditorLua.build(events, layers, SONG.song, stepMsAt, layerColors, layerMuted);

	function saveLua():Bool
	{
		#if sys
		try
		{
			var folder:String = getSongDataFolder();
			ensureDir(folder);
			var path:String = folder + CameraEditorLua.FILE_NAME;
			File.saveContent(path, buildLua());
			unsaved = false;
			showOutput('Lua exported to: $path');
			refreshSongInfo();
			return true;
		}
		catch(e:Dynamic)
		{
			showOutput('Error exporting Lua: $e', true);
		}
		#else
		showOutput('Exporting is not supported on this platform.', true);
		#end
		return false;
	}

	function loadLuaText(content:String):Bool
	{
		var parsed = CameraEditorLua.parse(content);
		if(parsed == null) return false;

		var snap:String = snapshot();
		events = parsed.events;
		if(parsed.layers.length > 0) layers = parsed.layers;
		layerColors = parsed.layerColors;
		layerMuted = parsed.layerMuted;
		selected = [];
		pushUndoSnapshot(snap);
		unsaved = false;
		onLayersChanged();
		onSelectionChanged();
		return true;
	}

	function loadFromSongFolder(?showErrors:Bool = true)
	{
		#if sys
		var path:String = getLuaPath();
		if(FileSystem.exists(path))
		{
			if(loadLuaText(File.getContent(path)))
			{
				undoStack = [];
				redoStack = [];
				unsaved = false;
				showOutput('Loaded ${events.length} camera event(s) from: $path');
				return;
			}
			if(showErrors) showOutput('That Lua has no Camera Editor data.', true);
			return;
		}
		if(showErrors) showOutput('No camera_events.lua found in: ${getSongDataFolder()}', true);
		#end
	}

	/** Convierte los eventos de camara ya presentes en el chart (V-Slice convertidos y Camera Follow Pos) en eventos del editor. */
	function importFromChartEvents()
	{
		var snap:String = snapshot();
		var added:Int = 0;
		if(SONG.events != null)
		{
			for (group in SONG.events)
			{
				var time:Float = group[0];
				var list:Array<Dynamic> = group[1];
				if(list == null) continue;
				for (e in list)
				{
					var name:String = Std.string(e[0]);
					var v1:String = (e[1] != null) ? Std.string(e[1]) : '';
					var v2:String = (e[2] != null) ? Std.string(e[2]) : '';
					var ev:CamEvent = null;

					if(name == 'Camera Follow Pos')
					{
						var px:Float = Std.parseFloat(v1);
						var py:Float = Std.parseFloat(v2);
						if(Math.isNaN(px) || Math.isNaN(py)) continue;
						ev = new CamEvent(CamEventType.FOCUS, time, defaultLayerFor(CamEventType.FOCUS));
						ev.char = -1;
						ev.x = px;
						ev.y = py;
					}
					else if(name.startsWith('vslice:'))
					{
						var kind:String = name.substr(7);
						if(!CamEventType.ALL.contains(kind)) continue;
						var v:Dynamic = null;
						try v = Json.parse(v1) catch(err:Dynamic) {}

						ev = new CamEvent(kind, time, defaultLayerFor(kind));
						switch(kind)
						{
							case 'FocusCamera':
								if(Std.isOfType(v, Int)) ev.char = v;
								else if(v != null)
								{
									if(v.char != null) ev.char = Std.int(v.char);
									if(v.x != null) ev.x = v.x;
									if(v.y != null) ev.y = v.y;
									if(v.duration != null) ev.duration = v.duration;
									if(v.ease != null) ev.ease = Std.string(v.ease);
								}
							case 'ZoomCamera':
								if(v != null)
								{
									if(v.zoom != null) ev.zoom = v.zoom;
									if(v.mode != null) ev.mode = Std.string(v.mode);
									if(v.duration != null) ev.duration = v.duration;
									if(v.ease != null) ev.ease = Std.string(v.ease);
								}
							case 'SetCameraBop':
								if(v != null && v.intensity != null) ev.intensity = v.intensity;
						}
						if(!CamEvent.EASES.contains(ev.ease)) ev.ease = (kind == CamEventType.FOCUS) ? 'CLASSIC' : 'linear';
					}

					if(ev != null)
					{
						events.push(ev);
						added++;
					}
				}
			}
		}

		if(added > 0) pushUndoSnapshot(snap);
		onSelectionChanged();
		showOutput(added > 0 ? 'Imported $added camera event(s) from the chart' : 'The chart has no camera events to import');
	}

	// =================================================================== NAVIGATION
	function togglePlayback()
	{
		if(FlxG.sound.music == null) return;
		if(!playing && Conductor.songPosition >= songLength - 50) seekTo(0);
		setPlaying(!playing);
	}

	function playtest()
	{
		if(!saveLua()) return;
		persistentUpdate = false;
		FlxG.mouse.visible = false;
		setPlaying(false);
		saveData.flush();
		StageData.loadDirectory(SONG);
		PlayState.chartingMode = true;
		LoadingState.loadAndSwitchState(new PlayState());
		ClientPrefs.toggleVolumeKeys(true);
	}

	function openChartEditor()
	{
		setPlaying(false);
		saveData.flush();
		FlxG.mouse.visible = false;
		LoadingState.loadAndSwitchState(new ChartingState(false), false);
	}

	/** Salida desde la rueda: siempre pide confirmacion para que un toque suelto no cierre el editor. */
	function confirmExit()
	{
		if(unsaved) tryExit(); // ya pregunta por el progreso sin guardar
		else openSubState(new Prompt('Exit the Camera Editor?', tryExit, null, 'Exit'));
	}

	function tryExit()
	{
		var func:Void->Void = function()
		{
			setPlaying(false);
			saveData.flush();
			FlxG.mouse.visible = false;
			if(returnToChart)
				LoadingState.loadAndSwitchState(new ChartingState(false), false);
			else
			{
				MusicBeatState.switchState(new MasterEditorMenu());
				FlxG.sound.playMusic(Paths.music('freakyMenu'));
			}
		};

		if(unsaved) openSubState(new Prompt('There\'s unsaved progress,\nare you sure you want to exit?', func, null, 'Exit'));
		else func();
	}

	function showOutput(message:String, isError:Bool = false)
	{
		if(outputTxt == null) return;
		outputTxt.text = message;
		outputTxt.color = isError ? FlxColor.RED : FlxColor.WHITE;
		outputAlpha = 3;
		outputTxt.alpha = 1;
		FlxG.sound.play(Paths.sound(isError ? 'cancelMenu' : 'scrollMenu'), 0.5);
	}

	public function UIEvent(id:String, sender:Dynamic)
	{
		if(id == PsychUIBox.DROP_EVENT && sender == mainBox && saveData != null)
		{
			saveData.data.mainBoxPosition = [mainBox.x, mainBox.y];
			saveData.flush();
		}
	}

	// =================================================================== UPDATE
	function formatTime(ms:Float):String
	{
		var total:Float = Math.max(0, ms);
		var minutes:Int = Math.floor(total / 60000);
		var seconds:Int = Math.floor((total % 60000) / 1000);
		var millis:Int = Math.floor(total % 1000);
		return (minutes < 10 ? '0' : '') + minutes + ':' + (seconds < 10 ? '0' : '') + seconds + '.' + (millis < 100 ? (millis < 10 ? '00' : '0') : '') + millis;
	}

	function pointerOverSprite(spr:FlxSprite):Bool
	{
		if (spr == null || !spr.visible) return false;
		var px:Float = pointerX();
		var py:Float = pointerY();
		return px >= spr.x && px <= spr.x + spr.width && py >= spr.y && py <= spr.y + spr.height;
	}

	function mouseOverUI():Bool
	{
		if(mainBox != null && mainBox.visible && !mainBox.isMinimized && pointerOverSprite(mainBox.bg)) return true;
		if(upperBox != null && !upperBox.isMinimized && pointerOverSprite(upperBox.bg)) return true;
		if(mainBox != null && mainBox.visible)
			for (tab in mainBox.tabs) if(pointerOverSprite(tab)) return true;
		if(upperBox != null)
			for (tab in upperBox.tabs) if(pointerOverSprite(tab)) return true;
		return false;
	}

	/** Single-finger touch acts as the editor pointer; mouse remains unchanged on desktop. */
	function pointerX():Float
	{
		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
			if (touch != null && (touch.pressed || touch.justPressed || touch.justReleased)) return touch.screenX;
		#end
		return FlxG.mouse.screenX;
	}

	function pointerY():Float
	{
		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
			if (touch != null && (touch.pressed || touch.justPressed || touch.justReleased)) return touch.screenY;
		#end
		return FlxG.mouse.screenY;
	}

	function pointerJustPressed():Bool
	{
		if (FlxG.mouse.justPressed) return true;
		#if FLX_TOUCH
		for (touch in FlxG.touches.list) if (touch != null && touch.justPressed) return true;
		#end
		return false;
	}

	function pointerJustReleased():Bool
	{
		if (FlxG.mouse.justReleased) return true;
		#if FLX_TOUCH
		for (touch in FlxG.touches.list) if (touch != null && touch.justReleased) return true;
		#end
		return false;
	}

	function pointerPressed():Bool
	{
		if (FlxG.mouse.pressed) return true;
		#if FLX_TOUCH
		for (touch in FlxG.touches.list) if (touch != null && touch.pressed) return true;
		#end
		return false;
	}

	override function update(elapsed:Float)
	{
		if(!fileDialog.completed)
		{
			lastFocus = PsychUIInputText.focusOn;
			return;
		}

		ClientPrefs.toggleVolumeKeys(PsychUIInputText.focusOn == null);
		uiTime += elapsed;
		if(pointerPressed() || pointerJustPressed() || pointerJustReleased()) lastTouchT = uiTime;
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			if(t != null && (t.pressed || t.justReleased)) lastTouchT = uiTime;
		#end
		outputAlpha = Math.max(0, outputAlpha - elapsed);
		if(outputTxt != null) outputTxt.alpha = Math.min(1, outputAlpha);

		// ---- tiempo
		var lastTime:Float = Conductor.songPosition;
		if(playing && FlxG.sound.music != null)
		{
			Conductor.songPosition = FlxG.sound.music.time;
			if(Conductor.songPosition >= songLength - 20) { setPlaying(false); }
			bopOffset = FlxMath.lerp(0, bopOffset, Math.exp(-elapsed * 3.125 * playbackRate));
		}
		else bopOffset = FlxMath.lerp(0, bopOffset, Math.exp(-elapsed * 6));

		super.update(elapsed);

		if(FlxG.sound.music != null && !playing)
			FlxG.sound.music.time = Conductor.songPosition;

		#if android
		if(subState == null && FlxG.android.justReleased.BACK)
		{
			// El gesto "atras" de Android llega justo despues de tocar la pantalla y NO es un Atras real.
			// Se ignora si hubo cualquier toque reciente, y ademas hace falta pulsar Atras DOS veces seguidas para salir.
			if(uiTime - lastTouchT > 0.6)
			{
				if(selected.length > 0 || panelForced) closePanel(); // primero se cierra el panel
				else if(uiTime - lastBackT < 2.0) { lastBackT = -10; tryExit(); }
				else { lastBackT = uiTime; showOutput('Press BACK again to exit'); }
			}
			return;
		}
		#end

		var canInput:Bool = (PsychUIInputText.focusOn == null && lastFocus == null);
		lastFocus = PsychUIInputText.focusOn;
		if(subState == null)
		{
			if(canInput) handleKeys(elapsed);
			handleMouse(elapsed);
		}

		if(playing) updateCharacters();

		// ---- camara simulada + vista
		simulate(Conductor.songPosition);
		applyView();
		updateOverlay();

		// ---- timeline: el cabezal esta fijo y es la linea la que se desliza debajo
		tlScroll = Conductor.songPosition - (playheadX - LABEL_W) / pxPerMs;
		if(Math.abs(Conductor.songPosition - lastTime) > 0.001) timelineDirty = true;
		if(timelineDirty) refreshTimeline();

		updatePanels();

		curBubbleTxt.text = formatTime(Conductor.songPosition);
		totalBubbleTxt.text = formatTime(songLength);

		var sec:Int = sectionAt(Conductor.songPosition);
		infoText.text = 'Camera: ' + Std.string(FlxMath.roundDecimal(simX, 0)) + ', ' + Std.string(FlxMath.roundDecimal(simY, 0)) +
			'   Zoom: ' + Std.string(FlxMath.roundDecimal(simZoom, 3)) + '   Bop x' + Std.string(FlxMath.roundDecimal(simBop, 2)) +
			'   Section ' + sec + (cameraViewMode ? '   [Camera View]' : '   [Free View]');
		infoText.color = FlxColor.WHITE;
	}

	function sumBeats(upTo:Int):Float
	{
		var total:Float = 0;
		for (i in 0...upTo) total += secBeats[i];
		return total;
	}

	override function beatHit()
	{
		super.beatHit();
		if(!playing) return;

		if(curBeat % 4 == 0) bopOffset += 0.015 * simBop;

		var chars:Array<Character> = [boyfriend, dad, gf];
		for (who in 0...3)
		{
			var c:Character = chars[who];
			if(c == null) continue;
			if(holdUntil.get(who) > 0) continue;
			if(curBeat % Std.int(Math.max(1, c.danceEveryNumBeats)) == 0) c.dance();
		}
	}

	function updateCharacters()
	{
		var chars:Array<Character> = [boyfriend, dad, gf];
		var anims:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

		while(notePtr < noteList.length && noteList[notePtr].t <= Conductor.songPosition)
		{
			var n:CamNote = noteList[notePtr++];
			if(Conductor.songPosition - n.t > 150) continue;
			var c:Character = chars[n.who];
			if(c == null) continue;
			c.playAnim(anims[n.data], true);
			c.holdTimer = 0;
			holdUntil.set(n.who, Conductor.songPosition + Conductor.stepCrochet * 4);
		}

		for (who in 0...3)
		{
			var until:Float = holdUntil.get(who);
			if(until > 0 && Conductor.songPosition >= until)
			{
				holdUntil.set(who, 0.0);
				if(chars[who] != null) chars[who].dance();
			}
		}
	}

	// =================================================================== VIEW
	function applyView()
	{
		if(cameraViewMode)
		{
			var fit:Float = Math.min(stageW / FlxG.width, STAGE_H / FlxG.height);
			viewZoom = (simZoom + bopOffset) * fit;
			viewCX = simX;
			viewCY = simY;
		}
		camStage.zoom = viewZoom;
		camStage.scroll.set(viewCX - camStage.width / 2, viewCY - camStage.height / 2);
	}

	inline function worldToViewX(wx:Float):Float
		return camStage.x + camStage.width / 2 + (wx - viewCX) * camStage.zoom;

	inline function worldToViewY(wy:Float):Float
		return camStage.y + camStage.height / 2 + (wy - viewCY) * camStage.zoom;

	inline function viewToWorldX(sx:Float):Float
		return viewCX + (sx - camStage.x - camStage.width / 2) / camStage.zoom;

	inline function viewToWorldY(sy:Float):Float
		return viewCY + (sy - camStage.y - camStage.height / 2) / camStage.zoom;

	/** Coloca un sprite recortado al viewport del stage (en coordenadas de pantalla). */
	function setClamped(spr:FlxSprite, x:Float, y:Float, w:Float, h:Float)
	{
		var x0:Float = Math.max(x, stageX);
		var y0:Float = Math.max(y, 0);
		var x1:Float = Math.min(x + w, stageX + stageW);
		var y1:Float = Math.min(y + h, STAGE_H);
		if(x1 <= x0 || y1 <= y0)
		{
			spr.visible = false;
			return;
		}
		spr.visible = true;
		setRect(spr, x0, y0, x1 - x0, y1 - y0);
	}

	function updateOverlay()
	{
		// --- rectangulo de la camara virtual
		var rw:Float = (FlxG.width / Math.max(simZoom, 0.001)) * camStage.zoom;
		var rh:Float = (FlxG.height / Math.max(simZoom, 0.001)) * camStage.zoom;
		var rx:Float = worldToViewX(simX) - rw / 2;
		var ry:Float = worldToViewY(simY) - rh / 2;

		var t:Float = 2;
		setClamped(rectBorders[0], rx, ry, rw, t);
		setClamped(rectBorders[1], rx, ry + rh - t, rw, t);
		setClamped(rectBorders[2], rx, ry, t, rh);
		setClamped(rectBorders[3], rx + rw - t, ry, t, rh);

		if(showPassepartout)
		{
			setClamped(dimRects[0], stageX, 0, stageW, ry);
			setClamped(dimRects[1], stageX, ry + rh, stageW, STAGE_H - (ry + rh));
			setClamped(dimRects[2], stageX, ry, rx - stageX, rh);
			setClamped(dimRects[3], rx + rw, ry, stageX + stageW - (rx + rw), rh);
		}
		else for (d in dimRects) d.visible = false;

		rectLabel.text = 'CAMERA  ' + Std.string(FlxMath.roundDecimal(simZoom, 2)) + 'x';
		rectLabel.setPosition(Math.max(stageX + 4, rx + 6), Math.max(ry + 6, 56));
		rectLabel.visible = (rx + 6 < stageX + stageW && ry < STAGE_H);

		// --- marcador del destino del evento Focus seleccionado
		var ev:CamEvent = primarySelected();
		var showMarker:Bool = (ev != null && ev.type == CamEventType.FOCUS);
		markerH.visible = markerV.visible = markerDot.visible = showMarker;
		if(showMarker)
		{
			var target:FlxPoint = eventTarget(ev, _tmpPoint);
			var mx:Float = worldToViewX(target.x);
			var my:Float = worldToViewY(target.y);
			var inside:Bool = (mx >= stageX && mx <= stageX + stageW && my >= 0 && my <= STAGE_H);
			markerH.visible = markerV.visible = markerDot.visible = inside;
			markerH.setPosition(mx - 13, my - 1);
			markerV.setPosition(mx - 1, my - 13);
			markerDot.setPosition(mx - 5, my - 5);
			markerDot.color = (dragMode == DRAG_MARKER) ? 0xFFFFFFFF : 0xFF42D4FF;
		}
	}

	// =================================================================== INPUT
	function handleKeys(elapsed:Float)
	{
		var ctrl:Bool = FlxG.keys.pressed.CONTROL;
		var shift:Bool = FlxG.keys.pressed.SHIFT;

		if(FlxG.keys.justPressed.ESCAPE)
		{
			tryExit();
			return;
		}
		if(FlxG.keys.justPressed.ENTER)
		{
			playtest();
			return;
		}
		if(FlxG.keys.justPressed.SPACE) togglePlayback();

		if(ctrl)
		{
			if(FlxG.keys.justPressed.Z) undo();
			else if(FlxG.keys.justPressed.Y) redo();
			else if(FlxG.keys.justPressed.C) copySelected();
			else if(FlxG.keys.justPressed.X) { copySelected(); deleteSelected(); }
			else if(FlxG.keys.justPressed.V) pasteClipboard();
			else if(FlxG.keys.justPressed.D) duplicateSelected();
			else if(FlxG.keys.justPressed.A) selectAll();
			else if(FlxG.keys.justPressed.S) saveLua();
		}
		else
		{
			if(FlxG.keys.justPressed.DELETE || FlxG.keys.justPressed.BACKSPACE) deleteSelected();
			if(FlxG.keys.justPressed.ONE) addEventAtPlayhead(CamEventType.FOCUS);
			if(FlxG.keys.justPressed.TWO) addEventAtPlayhead(CamEventType.ZOOM);
			if(FlxG.keys.justPressed.THREE) addEventAtPlayhead(CamEventType.BOP);
		}

		if(FlxG.keys.justPressed.HOME) seekTo(0);
		if(FlxG.keys.justPressed.END) seekTo(songLength - 1);

		if(FlxG.keys.justPressed.LEFT != FlxG.keys.justPressed.RIGHT)
		{
			var dir:Int = FlxG.keys.justPressed.LEFT ? -1 : 1;
			var sec:Int = sectionAt(Conductor.songPosition);
			var amount:Float = ctrl ? secCrochets[sec] * 4 : (shift ? snapStepMs() : secCrochets[sec]);
			if(playing) setPlaying(false);
			seekTo(snapTime(Conductor.songPosition + dir * amount));
		}

		if(FlxG.keys.justPressed.PAGEUP) { layerScroll = Std.int(Math.max(0, layerScroll - 1)); timelineDirty = true; }
		if(FlxG.keys.justPressed.PAGEDOWN) { layerScroll = Std.int(FlxMath.bound(layerScroll + 1, 0, Math.max(0, layers.length - VISIBLE_ROWS))); timelineDirty = true; }

		if(FlxG.keys.justPressed.UP != FlxG.keys.justPressed.DOWN)
		{
			// mover los eventos seleccionados de capa
			if(selected.length > 0)
			{
				var dl:Int = FlxG.keys.justPressed.UP ? -1 : 1;
				var snap:String = snapshot();
				var changed:Bool = false;
				for (ev in selected)
				{
					var nl:Int = Std.int(FlxMath.bound(ev.layer + dl, 0, layers.length - 1));
					if(nl != ev.layer) { ev.layer = nl; changed = true; }
				}
				if(changed) { pushUndoSnapshot(snap); refreshEventPanel(); }
			}
		}
	}

	function handleMouse(elapsed:Float)
	{
		var mx:Float = pointerX();
		var my:Float = pointerY();
		var overUI:Bool = mouseOverUI();

		// botones propios (barra izquierda, rueda, chips...) y gestos de dos dedos.
		// La "X" del panel esta dibujada ENCIMA del panel: sin esta excepcion el panel se comia el toque
		// (overUI = true) y la X nunca respondia.
		var uiForTaps:Bool = overUI;
		if(overUI && closeBoxBtn != null && closeBoxBtn.visible && tapHit(closeBoxBtn, mx, my)) uiForTaps = false;
		if(updateTaps(mx, my, uiForTaps)) return;
		if(handleGestures(overUI)) return;

		var inStage:Bool = (!overUI && mx >= stageX && mx < stageX + stageW && my >= 0 && my < STAGE_H);
		var inTimeline:Bool = (!overUI && my >= TOOLBAR_Y && mx >= LABEL_W && mx < FlxG.width - 6);

		// ---------- rueda
		if(FlxG.mouse.wheel != 0 && !overUI)
		{
			if(inStage && !cameraViewMode)
			{
				var wx:Float = viewToWorldX(mx);
				var wy:Float = viewToWorldY(my);
				viewZoom = FlxMath.bound(viewZoom * Math.pow(1.12, FlxG.mouse.wheel), 0.05, 3);
				camStage.zoom = viewZoom;
				viewCX = wx - (mx - camStage.x - camStage.width / 2) / viewZoom;
				viewCY = wy - (my - camStage.y - camStage.height / 2) / viewZoom;
			}
			else if(inTimeline)
			{
				if(FlxG.keys.pressed.CONTROL)
					zoomTimeline(FlxG.mouse.wheel > 0 ? 1.15 : 1 / 1.15);
				else if(FlxG.keys.pressed.SHIFT)
				{
					layerScroll = Std.int(FlxMath.bound(layerScroll - FlxG.mouse.wheel, 0, Math.max(0, layers.length - VISIBLE_ROWS)));
					timelineDirty = true;
				}
				else
				{
					if(playing) setPlaying(false);
					seekTo(Math.max(0, Conductor.songPosition - FlxG.mouse.wheel * visibleSpanMs() * 0.05));
				}
			}
		}

		// ---------- paneo de la vista libre (rueda central / boton derecho)
		if((FlxG.mouse.justPressedMiddle || FlxG.mouse.justPressedRight) && inStage && !cameraViewMode)
		{
			dragMode = DRAG_PAN;
			panByTouch = false;
			dragStartMX = mx;
			dragStartMY = my;
			panStartCX = viewCX;
			panStartCY = viewCY;
		}
		if(dragMode == DRAG_PAN)
		{
			// Con el dedo (o clic izquierdo sobre una zona vacia) se mantiene el arrastre con el puntero normal;
			// con el mouse se mantiene mientras siga pulsado el boton central/derecho.
			var panHeld:Bool = panByTouch ? pointerPressed() : (FlxG.mouse.pressedMiddle || FlxG.mouse.pressedRight);
			if(panHeld)
			{
				viewCX = panStartCX - (mx - dragStartMX) / camStage.zoom;
				viewCY = panStartCY - (my - dragStartMY) / camStage.zoom;
			}
			else
			{
				dragMode = DRAG_NONE;
				panByTouch = false;
			}
			return;
		}

		// ---------- boton derecho sobre la linea de tiempo: tambien desliza el tiempo
		if(FlxG.mouse.justPressedRight && inTimeline && dragMode == DRAG_NONE)
		{
			beginTimePan(mx, false);
			rightPanning = true;
		}

		// ---------- inicio de click
		if(pointerJustPressed() && !overUI)
		{
			if(inStage) startStageClick(mx, my);
			else if(inTimeline) startTimelineClick(mx, my);
		}

		// ---------- arrastre
		if(dragMode == DRAG_MOVE && !dragCommitted && !longPressed && pointerPressed())
		{
			// pulsacion larga sobre un evento = activar multiseleccion (como en un editor de video)
			pressHold += elapsed;
			if(pressHold > 0.5)
			{
				longPressed = true;
				multiSelect = true;
				if(multiButton != null) multiButton.txt.text = 'Multi: ON';
				showOutput('Multi-select ON: tap events to add / remove them');
			}
		}

		if(dragMode != DRAG_NONE)
		{
			if(pointerPressed() || (rightPanning && FlxG.mouse.pressedRight)) updateDrag(mx, my);
			else endDrag();
		}
	}

	/** Gestos de dos dedos: pellizco = zoom, arrastrar = mover el tiempo (timeline) o la vista (stage). */
	function handleGestures(overUI:Bool):Bool
	{
		#if FLX_TOUCH
		var pressed:Array<FlxTouch> = [];
		for (t in FlxG.touches.list)
			if(t != null && t.pressed) pressed.push(t);

		if(pressed.length < 2)
		{
			// toque corto con dos dedos = deshacer
			// toque corto: dos dedos = deshacer, tres dedos = rehacer
			if(pinchActive && !pinchMoved && uiTime - pinchStartT < 0.3)
			{
				if(pinchMaxFingers >= 3) redo();
				else undo();
			}
			pinchActive = false;
			pinchMaxFingers = 0;
			return false;
		}
		if(overUI) return true;

		var a:FlxTouch = pressed[0];
		var b:FlxTouch = pressed[1];
		var dx:Float = a.screenX - b.screenX;
		var dy:Float = a.screenY - b.screenY;
		var dist:Float = Math.sqrt(dx * dx + dy * dy);
		var midX:Float = (a.screenX + b.screenX) / 2;
		var midY:Float = (a.screenY + b.screenY) / 2;

		if(pressed.length > pinchMaxFingers) pinchMaxFingers = pressed.length;

		if(!pinchActive)
		{
			pinchActive = true;
			pinchMaxFingers = pressed.length;
			pinchDist = dist;
			pinchMidX = midX;
			pinchMidY = midY;
			pinchStartT = uiTime;
			pinchStartDist = dist;
			pinchStartMX = midX;
			pinchStartMY = midY;
			pinchMoved = false;
			dragMode = DRAG_NONE;
			dragAnchor = null;
			dragSnapshot = null;
			if(pressedTap != null)
			{
				pressedTap.bg.alpha = 1;
				pressedTap = null;
			}
			return true;
		}

		if(Math.abs(dist - pinchStartDist) > 14 || Math.abs(midX - pinchStartMX) > 14 || Math.abs(midY - pinchStartMY) > 14) pinchMoved = true;

		if(midY >= TOOLBAR_Y)
		{
			if(dist > 20 && pinchDist > 20) zoomTimeline(dist / pinchDist);
			if(playing) setPlaying(false);
			seekTo(Math.max(0, Conductor.songPosition - (midX - pinchMidX) / pxPerMs));
			var rowDelta:Float = (midY - pinchMidY) / ROW_H;
			if(Math.abs(rowDelta) >= 1)
			{
				layerScroll = Std.int(FlxMath.bound(layerScroll - Math.round(rowDelta), 0, Math.max(0, layers.length - VISIBLE_ROWS)));
				pinchMidY = midY;
				timelineDirty = true;
			}
		}
		else if(!cameraViewMode && midX >= stageX && midX < stageX + stageW)
		{
			var wx:Float = viewToWorldX(midX);
			var wy:Float = viewToWorldY(midY);
			if(dist > 20 && pinchDist > 20) viewZoom = FlxMath.bound(viewZoom * (dist / pinchDist), 0.05, 3);
			camStage.zoom = viewZoom;
			viewCX = wx - (midX - camStage.x - camStage.width / 2) / viewZoom - (midX - pinchMidX) / viewZoom;
			viewCY = wy - (midY - camStage.y - camStage.height / 2) / viewZoom - (midY - pinchMidY) / viewZoom;
		}

		pinchDist = dist;
		pinchMidX = midX;
		if(!(midY >= TOOLBAR_Y && Math.abs(midY - pinchMidY) < ROW_H)) pinchMidY = midY;
		return true;
		#else
		return false;
		#end
	}

	function beginTimePan(mx:Float, tapSeeks:Bool)
	{
		dragMode = DRAG_TLPAN;
		dragStartMX = mx;
		tlPanStartScroll = Conductor.songPosition; // (aqui guarda el tiempo con el que empezo el arrastre)
		tlPanMoved = false;
		tlPanStartTime = tapSeeks ? xToTime(mx) : -1;
	}

	function startStageClick(mx:Float, my:Float)
	{
		var ev:CamEvent = primarySelected();
		if(ev != null && ev.type == CamEventType.FOCUS && !cameraViewMode)
		{
			var target:FlxPoint = eventTarget(ev, _tmpPoint);
			var tx:Float = worldToViewX(target.x);
			var ty:Float = worldToViewY(target.y);
			if(Math.abs(mx - tx) <= 14 && Math.abs(my - ty) <= 14)
			{
				dragMode = DRAG_MARKER;
				dragSnapshot = snapshot();
				dragCommitted = false;
				return;
			}
		}
		if(ev != null && ev.type == CamEventType.FOCUS && cameraViewMode)
			showOutput('Switch to Free View to drag the focus target.');

		// Arrastrar con un dedo sobre una zona vacia del stage = mover la vista libre (antes solo se podia con 2 dedos)
		if(!cameraViewMode)
		{
			dragMode = DRAG_PAN;
			panByTouch = true;
			dragStartMX = mx;
			dragStartMY = my;
			panStartCX = viewCX;
			panStartCY = viewCY;
		}
	}

	function startTimelineClick(mx:Float, my:Float)
	{
		var inRows:Bool = (my >= ROWS_Y && my < ROWS_Y + VISIBLE_ROWS * ROW_H);

		// la regla / burbujas: arrastrar mueve el tiempo
		tapRowLayer = -1;
		if(!inRows)
		{
			beginTimePan(mx, true);
			return;
		}

		var layer:Int = layerAtY(my);
		var b:CamBlock = blockAt(mx, my);
		if(b != null)
		{
			if(playing) setPlaying(false);
			var shift:Bool = FlxG.keys.pressed.SHIFT || FlxG.keys.pressed.CONTROL || multiSelect;
			if(shift)
			{
				if(selected.contains(b.ev)) selected.remove(b.ev);
				else selected.push(b.ev);
			}
			else if(!selected.contains(b.ev)) selected = [b.ev];

			curLayer = b.ev.layer;
			onSelectionChanged();

			dragAnchor = b.ev;
			dragStartMX = mx;
			dragStartMY = my;
			dragSnapshot = snapshot();
			dragCommitted = false;
			dragOrig = [for (e in selected) {ev: e, time: e.time, layer: e.layer, duration: e.duration}];
			dragMode = (b.ev.hasDuration() && mx >= b.x + b.w - EDGE_GRAB && b.w > EDGE_GRAB * 2) ? DRAG_RESIZE : DRAG_MOVE;
			pressHold = 0;
			longPressed = false;
			return;
		}

		// zona vacia: deseleccionar; arrastrar mueve el tiempo y un toque coloca el cabezal ahi
		curLayer = layer;
		tapRowLayer = layer;
		if(selected.length > 0 && !multiSelect) selected = [];
		onSelectionChanged();
		beginTimePan(mx, true);
	}

	function updateDrag(mx:Float, my:Float)
	{
		switch(dragMode)
		{
			case 1: // DRAG_SCRUB
				var t:Float = xToTime(mx);
				seekTo(FlxG.keys.pressed.SHIFT ? t : (my >= ROWS_Y ? snapTime(t) : t));

			case 6: // DRAG_TLPAN (deslizar la linea = mover el tiempo)
				if(Math.abs(mx - dragStartMX) > 6) tlPanMoved = true;
				if(tlPanMoved)
				{
					if(playing) setPlaying(false);
					seekTo(Math.max(0, tlPanStartScroll - (mx - dragStartMX) / pxPerMs));
				}

			case 2: // DRAG_MOVE
				if(dragAnchor == null) return;
				var dt:Float = (mx - dragStartMX) / pxPerMs;
				var anchorOrig:{ev:CamEvent, time:Float, layer:Int, duration:Float} = null;
				for (o in dragOrig) if(o.ev == dragAnchor) anchorOrig = o;
				if(anchorOrig == null) return;

				var newAnchor:Float = snapTime(anchorOrig.time + dt);
				var delta:Float = newAnchor - anchorOrig.time;
				var dLayer:Int = layerAtY(my) - layerAtY(dragStartMY);

				if(!dragCommitted && (Math.abs(delta) > 0.5 || dLayer != 0))
				{
					dragCommitted = true;
					pushUndoSnapshot(dragSnapshot);
				}
				if(!dragCommitted) return;

				for (o in dragOrig)
				{
					o.ev.time = Math.max(0, o.time + delta);
					o.ev.layer = Std.int(FlxMath.bound(o.layer + dLayer, 0, layers.length - 1));
				}
				sortedDirty = true;
				timelineDirty = true;
				if(selected.length == 1 || selected.contains(dragAnchor)) refreshEventPanel();

			case 3: // DRAG_RESIZE
				if(dragAnchor == null) return;
				var anchorOrig:{ev:CamEvent, time:Float, layer:Int, duration:Float} = null;
				for (o in dragOrig) if(o.ev == dragAnchor) anchorOrig = o;
				if(anchorOrig == null) return;

				var stepMs:Float = stepMsAt(dragAnchor.time);
				var endTime:Float = snapTime(xToTime(mx));
				var newDur:Float = Math.max(0.25, (endTime - dragAnchor.time) / stepMs);
				var delta:Float = newDur - anchorOrig.duration;

				if(!dragCommitted && Math.abs(delta) > 0.01)
				{
					dragCommitted = true;
					pushUndoSnapshot(dragSnapshot);
				}
				if(!dragCommitted) return;

				for (o in dragOrig)
					if(o.ev.hasDuration()) o.ev.duration = Math.max(0.25, FlxMath.roundDecimal(o.duration + delta, 3));
				sortedDirty = true;
				timelineDirty = true;
				refreshEventPanel();

			case 4: // DRAG_MARKER
				var ev:CamEvent = primarySelected();
				if(ev == null || ev.type != CamEventType.FOCUS) return;

				var wx:Float = viewToWorldX(mx);
				var wy:Float = viewToWorldY(my);
				var nx:Float = wx;
				var ny:Float = wy;
				if(ev.char >= 0)
				{
					charPoint(ev.char, _tmpPoint);
					nx = wx - _tmpPoint.x;
					ny = wy - _tmpPoint.y;
				}
				if(FlxG.keys.pressed.SHIFT) { nx = Math.round(nx / 10) * 10; ny = Math.round(ny / 10) * 10; }
				else { nx = Math.round(nx); ny = Math.round(ny); }

				if(!dragCommitted && (nx != ev.x || ny != ev.y))
				{
					dragCommitted = true;
					pushUndoSnapshot(dragSnapshot);
				}
				if(!dragCommitted) return;

				for (e in selected)
				{
					if(e.type == CamEventType.FOCUS && (e == ev || e.char == ev.char))
					{
						e.x = nx;
						e.y = ny;
					}
				}
				sortedDirty = true;
				refreshEventPanel();
		}
	}

	function endDrag()
	{
		rightPanning = false;
		if(dragMode == DRAG_TLPAN && !tlPanMoved && tlPanStartTime >= 0)
		{
			if(playing) setPlaying(false);
			seekTo(snapTime(tlPanStartTime));
			// doble toque en una fila vacia = crear un evento del tipo de esa capa
			if(tapRowLayer >= 0 && uiTime - lastTapTime < 0.35 && Math.abs(dragStartMX - lastTapMX) < 28)
			{
				addEventAtPlayhead(typeForLayer(tapRowLayer), tapRowLayer);
				lastTapTime = -10;
			}
			else
			{
				lastTapTime = uiTime;
				lastTapMX = dragStartMX;
			}
		}
		dragMode = DRAG_NONE;
		dragAnchor = null;
		dragOrig = [];
		dragSnapshot = null;
		timelineDirty = true;
	}

	// =================================================================== CLEANUP
	override function destroy()
	{
		setPlaying(false);
		ClientPrefs.toggleVolumeKeys(true);
		vocals = FlxDestroyUtil.destroy(vocals);
		opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
		_tmpPoint = FlxDestroyUtil.put(_tmpPoint);
		_tmpPoint2 = FlxDestroyUtil.put(_tmpPoint2);
		mainBoxPosition = FlxDestroyUtil.put(mainBoxPosition);
		super.destroy();
	}
}
