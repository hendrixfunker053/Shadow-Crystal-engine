package states.editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.text.FlxText.FlxTextBorderStyle;
import openfl.display.BitmapData;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.FileFilter;
import objects.quickpanel.QuickPanelButton;
#if mobile
import mobile.MobileFileReference as FileReference;
#else
import openfl.net.FileReference;
#end

/** Definicion de un bloque. `$1..$4` en las plantillas se reemplazan por los argumentos del bloque. */
typedef BlockDef =
{
	var name:String;
	var lua:String;
	var hx:String;
	var labels:Array<String>;
	var defs:Array<String>;
	var event:Bool; // abre una funcion (onCreate, onBeatHit...)
	var decl:Bool; // el 1er argumento es una variable/objeto que HScript debe declarar arriba del script
	var flow:String; // "", "open", "else" o "close" (If / Else / Repeat / End)
}

typedef Block =
{
	var def:BlockDef;
	var args:Array<String>;
	var color:FlxColor;
	var bg:FlxSprite;
	var label:FlxText;
}

typedef PreviewProp =
{
	var name:String;
	var sprite:FlxSprite;
	var label:FlxText;
	var asset:String;
	var alpha:Float;
	var scale:Float;
}

typedef Btn =
{
	var bg:FlxSprite;
	var txt:FlxText;
	var cb:Void->Void;
}

typedef Handler =
{
	var header:String;
	var lines:Array<String>;
	var indent:Int;
}

/**
 * Crystal Script Studio
 * Editor visual de scripts en general (Lua y HScript): eventos de PlayState, objetos, propiedades,
 * tweens, camara, audio, logica y variables. Antes era "Crystal HUD Studio" (solo HUD).
 * Se arman los bloques en el workspace, se editan sus argumentos y se exporta el script.
 */
class CrystalScriptStudioState extends MusicBeatState
{
	static final PURPLE:FlxColor = 0xFF914DFF;

	static final CATEGORIES:Array<String> = [
		"EVENTS", "GAMEPLAY", "OBJECTS", "PROPERTIES", "ANIMATIONS", "CAMERA", "AUDIO", "LOGIC", "VARIABLES", "GAME DATA"
	];

	static function ev(name:String, lua:String, hx:String):BlockDef
		return {name: name, lua: lua, hx: hx, labels: [], defs: [], event: true, decl: false, flow: ""};

	static function bl(name:String, lua:String, hx:String, ?labels:Array<String>, ?defs:Array<String>, decl:Bool = false, flow:String = ""):BlockDef
		return {
			name: name,
			lua: lua,
			hx: hx,
			labels: labels == null ? [] : labels,
			defs: defs == null ? [] : defs,
			event: false,
			decl: decl,
			flow: flow
		};

	static var BLOCKS:Array<Array<BlockDef>> = [
		// 0 EVENTS
		[
			ev("onCreate", "onCreate()", "onCreate()"),
			ev("onCreatePost", "onCreatePost()", "onCreatePost()"),
			ev("onUpdate", "onUpdate(elapsed)", "onUpdate(elapsed)"),
			ev("onSongStart", "onSongStart()", "onSongStart()"),
			ev("onEndSong", "onEndSong()", "onEndSong()"),
			ev("onStepHit", "onStepHit()", "onStepHit()"),
			ev("onBeatHit", "onBeatHit()", "onBeatHit()"),
			ev("onSectionHit", "onSectionHit()", "onSectionHit()")
		],
		// 1 GAMEPLAY
		[
			ev("goodNoteHit", "goodNoteHit(id, direction, noteType, isSustainNote)", "goodNoteHit(note)"),
			ev("noteMiss", "noteMiss(id, direction, noteType, isSustainNote)", "noteMiss(note)"),
			ev("opponentNoteHit", "opponentNoteHit(id, direction, noteType, isSustainNote)", "opponentNoteHit(note)"),
			ev("onKeyPress", "onKeyPress(key)", "onKeyPress(key)"),
			ev("onEvent", "onEvent(name, value1, value2)", "onEvent(name, value1, value2)"),
			ev("onGameOver", "onGameOver()", "onGameOver()"),
			ev("onPause", "onPause()", "onPause()"),
			ev("onResume", "onResume()", "onResume()")
		],
		// 2 OBJECTS
		[
			bl("Create text",
				"makeLuaText('$1', '$2', 400, $3, $4)\nsetTextSize('$1', 24)\nsetObjectCamera('$1', 'camHUD')\naddLuaText('$1')",
				"$1 = new FlxText($3, $4, 400, '$2', 24);\n$1.cameras = [game.camHUD];\ngame.add($1);",
				["Name", "Text", "X", "Y"], ["myText", "Hello!", "100", "100"], true),
			bl("Create sprite",
				"makeLuaSprite('$1', '$2', $3, $4)\nsetObjectCamera('$1', 'camHUD')\naddLuaSprite('$1', true)",
				"$1 = new FlxSprite($3, $4).loadGraphic(Paths.image('$2'));\n$1.cameras = [game.camHUD];\ngame.add($1);",
				["Name", "Image", "X", "Y"], ["mySprite", "myImage", "100", "100"], true),
			bl("Create box",
				"makeLuaSprite('$1', nil, $3, $4)\nmakeGraphic('$1', 100, 100, '$2')\nsetObjectCamera('$1', 'camHUD')\naddLuaSprite('$1', true)",
				"$1 = new FlxSprite($3, $4).makeGraphic(100, 100, 0xFF$2);\n$1.cameras = [game.camHUD];\ngame.add($1);",
				["Name", "Color (hex)", "X", "Y"], ["myBox", "FFFFFF", "100", "100"], true),
			bl("Remove object", "removeLuaSprite('$1', true)", "game.remove($1, true);\n$1.destroy();", ["Name"], ["mySprite"])
		],
		// 3 PROPERTIES
		[
			bl("Set position", "setProperty('$1.x', $2)\nsetProperty('$1.y', $3)", "$1.x = $2;\n$1.y = $3;", ["Object", "X", "Y"],
				["mySprite", "100", "100"]),
			bl("Set scale", "scaleObject('$1', $2, $2)", "$1.scale.set($2, $2);", ["Object", "Scale"], ["mySprite", "1"]),
			bl("Set alpha", "setProperty('$1.alpha', $2)", "$1.alpha = $2;", ["Object", "Alpha"], ["mySprite", "1"]),
			bl("Set visibility", "setProperty('$1.visible', $2)", "$1.visible = $2;", ["Object", "true / false"], ["mySprite", "true"]),
			bl("Set angle", "setProperty('$1.angle', $2)", "$1.angle = $2;", ["Object", "Angle"], ["mySprite", "0"]),
			bl("Set color", "setProperty('$1.color', getColorFromHex('$2'))", "$1.color = 0xFF$2;", ["Object", "Color (hex)"],
				["mySprite", "FFFFFF"]),
			bl("Set text", "setTextString('$1', '$2')", "$1.text = '$2';", ["Text object", "Text"], ["myText", "Hello!"]),
			bl("Set game property", "setProperty('$1', $2)", "game.$1 = $2;", ["Property", "Value"], ["health", "1"])
		],
		// 4 ANIMATIONS
		[
			bl("Tween X", "doTweenX('tween$1X', '$1', $2, $3, '$4')", "FlxTween.tween($1, {x: $2}, $3, {ease: FlxEase.$4});",
				["Object", "To X", "Seconds", "Ease"], ["mySprite", "500", "1", "quadOut"]),
			bl("Tween Y", "doTweenY('tween$1Y', '$1', $2, $3, '$4')", "FlxTween.tween($1, {y: $2}, $3, {ease: FlxEase.$4});",
				["Object", "To Y", "Seconds", "Ease"], ["mySprite", "300", "1", "quadOut"]),
			bl("Tween alpha", "doTweenAlpha('tween$1A', '$1', $2, $3, '$4')", "FlxTween.tween($1, {alpha: $2}, $3, {ease: FlxEase.$4});",
				["Object", "To alpha", "Seconds", "Ease"], ["mySprite", "0", "1", "linear"]),
			bl("Tween scale",
				"doTweenX('tween$1SX', '$1.scale', $2, $3, '$4')\ndoTweenY('tween$1SY', '$1.scale', $2, $3, '$4')",
				"FlxTween.tween($1.scale, {x: $2, y: $2}, $3, {ease: FlxEase.$4});",
				["Object", "To scale", "Seconds", "Ease"], ["mySprite", "1.5", "1", "quadOut"]),
			bl("Tween angle", "doTweenAngle('tween$1R', '$1', $2, $3, '$4')", "FlxTween.tween($1, {angle: $2}, $3, {ease: FlxEase.$4});",
				["Object", "To angle", "Seconds", "Ease"], ["mySprite", "360", "1", "quadOut"]),
			bl("Play animation", "objectPlayAnimation('$1', '$2', true)", "$1.animation.play('$2', true);", ["Object", "Animation"],
				["mySprite", "idle"]),
			bl("Cancel tween", "cancelTween('$1')", "FlxTween.cancelTweensOf($1);", ["Tag / Object"], ["mySprite"]),
			bl("Start timer", "runTimer('$1', $2)", "new FlxTimer().start($2, function(tmr:FlxTimer)\n{\n  // ...\n});", ["Tag", "Seconds"],
				["myTimer", "1"])
		],
		// 5 CAMERA
		[
			bl("Camera zoom", "setProperty('defaultCamZoom', $1)", "game.defaultCamZoom = $1;", ["Zoom"], ["0.9"]),
			bl("Camera shake", "cameraShake('$1', $2, $3)", "game.$1.shake($2, $3);", ["camGame / camHUD", "Intensity", "Seconds"],
				["camGame", "0.01", "0.5"]),
			bl("Camera flash", "cameraFlash('$1', '$2', $3)", "game.$1.flash(0xFF$2, $3);", ["camGame / camHUD", "Color (hex)", "Seconds"],
				["camHUD", "FFFFFF", "0.5"]),
			bl("Camera fade", "cameraFade('$1', '$2', $3)", "game.$1.fade(0xFF$2, $3);", ["camGame / camHUD", "Color (hex)", "Seconds"],
				["camHUD", "000000", "1"]),
			bl("Focus camera", "cameraSetTarget('$1')", "game.moveCamera('$1' == 'dad');", ["dad / boyfriend"], ["boyfriend"]),
			bl("Camera bop", "setProperty('camGame.zoom', getProperty('camGame.zoom') + $1)", "game.camGame.zoom += $1;", ["Amount"],
				["0.03"])
		],
		// 6 AUDIO
		[
			bl("Play sound", "playSound('$1', $2)", "FlxG.sound.play(Paths.sound('$1'), $2);", ["Sound", "Volume"], ["confirmMenu", "1"]),
			bl("Play music", "playMusic('$1', $2, true)", "FlxG.sound.playMusic(Paths.music('$1'), $2);", ["Music", "Volume"],
				["freakyMenu", "1"]),
			bl("Set song speed", "setProperty('playbackRate', $1)", "game.playbackRate = $1;", ["Speed"], ["1"])
		],
		// 7 LOGIC
		[
			bl("If", "if $1 then", "if ($1)\n{", ["Condition"], ["curBeat % 4 == 0"], false, "open"),
			bl("Else", "else", "} else {", null, null, false, "else"),
			bl("Repeat", "for i = 1, $1 do", "for (i in 0...$1)\n{", ["Times"], ["3"], false, "open"),
			bl("End", "end", "}", null, null, false, "close"),
			bl("Print debug text", "debugPrint('$1')", "debugPrint('$1');", ["Text"], ["Hello!"]),
			bl("Comment", "-- $1", "// $1", ["Comment"], ["my note"])
		],
		// 8 VARIABLES
		[
			bl("Set variable", "$1 = $2", "$1 = $2;", ["Name", "Value"], ["myVar", "0"], true),
			bl("Change variable", "$1 = $1 + $2", "$1 += $2;", ["Name", "Amount"], ["myVar", "1"], true),
			bl("Set shared var", "setVar('$1', $2)", "setVar('$1', $2);", ["Name", "Value"], ["myVar", "0"]),
			bl("Get shared var", "local $1 = getVar('$2')", "var $1 = getVar('$2');", ["Local name", "Shared var"], ["value", "myVar"])
		],
		// 9 GAME DATA
		[
			bl("Get score", "local $1 = getProperty('songScore')", "var $1 = game.songScore;", ["Local name"], ["score"]),
			bl("Get combo", "local $1 = getProperty('combo')", "var $1 = game.combo;", ["Local name"], ["combo"]),
			bl("Get misses", "local $1 = getProperty('songMisses')", "var $1 = game.songMisses;", ["Local name"], ["misses"]),
			bl("Get health", "local $1 = getProperty('health')", "var $1 = game.health;", ["Local name"], ["health"]),
			bl("Get song position", "local $1 = getSongPosition()", "var $1 = Conductor.songPosition;", ["Local name"], ["songPosition"]),
			bl("Get current beat", "local $1 = curBeat", "var $1 = curBeat;", ["Local name"], ["beat"])
		]
	];

	// ---- layout
	var wsX:Float = 186;
	var wsW:Float = 480;
	var wsTop:Float = 118;
	var wsBottom:Float = 0;
	var rightX:Int = 0;
	var rightW:Int = 0;
	var propY:Int = 0;

	static inline final BLOCK_STEP:Float = 36;
	static inline final BLOCK_H:Int = 31;

	// ---- estado
	var language:Int = 0; // 0 = Lua, 1 = HScript
	var selectedCategory:Int = 0;
	var blocks:Array<Block> = [];
	var props:Array<PreviewProp> = [];
	var selBlock:Int = -1;
	var selProp:Int = -1;
	var wsScroll:Float = 0;
	var previewVisible:Bool = true;
	var codeVisible:Bool = false;

	// ---- UI
	var buttons:Array<Btn> = [];
	var categoryButtons:Array<FlxText> = [];
	var toolBgs:Array<FlxSprite> = [];
	var toolTexts:Array<FlxText> = [];
	var langBtn:Btn;
	var selection:FlxSprite;
	var previewPanel:FlxSprite;
	var previewTitle:FlxText;
	var propertiesText:FlxText;
	var statusText:FlxText;
	var argInputs:Array<PsychUIInputText> = [];
	var argLabels:Array<FlxText> = [];
	var loadingInputs:Bool = false;

	// ---- codigo
	var codeBg:FlxSprite;
	var codeText:FlxText;
	var codeButtons:Array<Btn> = [];
	var codeString:String = "";
	var codeScroll:Float = 0;

	// ---- punteros / arrastre
	var wsPressY:Float = 0;
	var wsPressScroll:Float = 0;
	var wsPressBlock:Int = -1;
	var wsPressing:Bool = false;
	var wsDragging:Bool = false;
	var dragging:Bool = false;
	var dragOffsetX:Float = 0;
	var dragOffsetY:Float = 0;
	var codePressY:Float = 0;
	var codePressScroll:Float = 0;

	var file:FileReference;
	var saveRef:FileReference;
	#if mobile
	var pickingImage:Bool = false;
	#end

	var uiFont:String;

	override function create()
	{
		super.create();
		uiFont = QuickPanelButton.panelFont();
		FlxG.camera.bgColor = 0xFF08070C;
		FlxG.mouse.visible = true;

		var W:Int = FlxG.width;
		var H:Int = FlxG.height;
		rightX = Std.int(W * 0.59);
		rightW = W - rightX;
		propY = Std.int(H * 0.56);
		wsW = rightX - wsX - 12;
		wsBottom = H - 34;

		addRect(0, 0, W, H, 0xFF08070C);
		addRect(0, 0, W, 54, 0xFF15121D);
		addRect(0, 53, W, 2, PURPLE);

		addText(14, 13, 340, "CRYSTAL SCRIPT STUDIO", 22, FlxColor.WHITE);
		addHeader("PREVIEW", W - 560, togglePreview);
		addHeader("IMPORT IMAGE", W - 455, importImage);
		langBtn = addHeader("LANG: LUA", W - 350, toggleLanguage);
		addHeader("EXPORT", W - 245, showCode);

		// panel izquierdo: categorias + bloques
		addRect(0, 55, 178, H - 55, 0xFF121019);
		addRect(177, 55, 2, H - 55, PURPLE);
		addText(12, 62, 155, "CATEGORIES", 15, PURPLE);
		for (i in 0...CATEGORIES.length)
		{
			var t = addText(12, 86 + i * 26, 155, CATEGORIES[i], 13, FlxColor.WHITE);
			t.ID = i;
			categoryButtons.push(t);
		}
		addText(12, 86 + CATEGORIES.length * 26 + 6, 155, "BLOCKS", 15, PURPLE);

		// workspace
		addRect(179, 55, rightX - 179 - 2, H - 55, 0xFF1A1721);
		addRect(rightX - 4, 55, 2, H - 55, PURPLE);
		addText(wsX, 62, 250, "WORKSPACE", 16, PURPLE);
		addText(wsX, 86, wsW, "Tap a block on the left to add it. Drag to scroll, tap a block to edit it.", 11, 0xFFAAA3B4);

		selection = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		selection.color = PURPLE;
		selection.visible = false;
		selection.scrollFactor.set();
		add(selection);

		// preview (derecha, arriba)
		var previewH:Int = propY - 55;
		addRect(rightX, 55, rightW, previewH, 0xFF08080B);
		addText(rightX + 12, 62, rightW - 20, "PREVIEW", 16, PURPLE);
		previewPanel = new FlxSprite(rightX + 12, 90).makeGraphic(rightW - 24, previewH - 42, 0xFF171923);
		previewPanel.scrollFactor.set();
		add(previewPanel);
		previewTitle = addText(rightX + 22, 96, rightW - 44, "FRIDAY NIGHT FUNKIN'  |  IMPORTED IMAGES", 10, 0xFFBEB8C9);
		var guide = addText(rightX + 22, 120, rightW - 44, "Import an image and drag it around.\nIts position is exported as game coordinates.", 11,
			0xFF7E7890);
		guide.alignment = CENTER;

		// propiedades (derecha, abajo)
		addRect(rightX, propY, rightW, H - propY, 0xFF121019);
		addRect(rightX, propY, rightW, 2, PURPLE);
		addText(rightX + 12, propY + 8, rightW - 24, "PROPERTIES", 16, PURPLE);
		propertiesText = addText(rightX + 12, propY + 32, rightW - 24, "", 11, FlxColor.WHITE);

		for (i in 0...4)
		{
			var lbl = addText(rightX + 12, propY + 74 + i * 28, 120, "", 11, 0xFFBEB8C9);
			lbl.visible = false;
			argLabels.push(lbl);
			var input = new PsychUIInputText(rightX + 132, propY + 72 + i * 28, Std.int(rightW - 150), "", 10);
			input.visible = input.active = false;
			var idx:Int = i;
			input.onChange = function(old:String, cur:String)
			{
				if (loadingInputs || selBlock < 0 || selBlock >= blocks.length) return;
				blocks[selBlock].args[idx] = cur;
				refreshBlockLabel(blocks[selBlock]);
			};
			add(input);
			argInputs.push(input);
		}

		var by1:Float = H - 96;
		var by2:Float = H - 64;
		addButton(rightX + 12, by1, 82, 26, "UP", function() moveBlock(-1));
		addButton(rightX + 100, by1, 82, 26, "DOWN", function() moveBlock(1));
		addButton(rightX + 188, by1, 82, 26, "DELETE", deleteSelected);
		addButton(rightX + 12, by2, 82, 26, "SCALE -", function() scaleSelected(-0.1));
		addButton(rightX + 100, by2, 82, 26, "SCALE +", function() scaleSelected(0.1));
		addButton(rightX + 188, by2, 82, 26, "ALPHA -", function() alphaSelected(-0.1));
		addButton(rightX + 276, by2, 82, 26, "ALPHA +", function() alphaSelected(0.1));

		statusText = addText(190, H - 24, rightX - 200, "Ready.", 10, 0xFFAAA3B4);

		changeCategory(0);
		refreshProperties();

		#if mobile
		add(mobile.MobileButton.back());
		#end
	}

	// =================================================================== helpers de UI
	function addRect(x:Float, y:Float, w:Int, h:Int, color:FlxColor):FlxSprite
	{
		var s = new FlxSprite(x, y).makeGraphic(w, h, color);
		s.scrollFactor.set();
		add(s);
		return s;
	}

	function addText(x:Float, y:Float, w:Float, value:String, size:Int, color:FlxColor):FlxText
	{
		var t = new FlxText(x, y, w, value, size);
		t.setFormat(uiFont, size, color, LEFT, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.antialiasing = true;
		t.scrollFactor.set();
		add(t);
		return t;
	}

	function makeBtn(x:Float, y:Float, w:Int, h:Int, label:String, size:Int, cb:Void->Void, list:Array<Btn>):Btn
	{
		var bg = new FlxSprite(x, y).makeGraphic(w, h, 0xFF2A2433);
		bg.scrollFactor.set();
		add(bg);
		var t = new FlxText(x, y + (h - size - 4) / 2, w, label, size);
		t.setFormat(uiFont, size, 0xFFE3D5FF, CENTER, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.antialiasing = true;
		t.scrollFactor.set();
		add(t);
		var b:Btn = {bg: bg, txt: t, cb: cb};
		list.push(b);
		return b;
	}

	function addButton(x:Float, y:Float, w:Int, h:Int, label:String, cb:Void->Void):Btn
		return makeBtn(x, y, w, h, label, 11, cb, buttons);

	function addHeader(label:String, x:Float, cb:Void->Void):Btn
		return makeBtn(x, 12, 98, 30, label, 11, cb, buttons);

	function status(message:String):Void
	{
		if (statusText != null) statusText.text = message;
	}

	function categoryColor(index:Int):FlxColor
	{
		return switch (index)
		{
			case 0: 0xFFB38B26;
			case 1: 0xFFC0572B;
			case 2: 0xFF269C55;
			case 3: 0xFF287BC0;
			case 4: 0xFFD77B26;
			case 5: 0xFF2AA198;
			case 6: 0xFFB03A7E;
			case 7: 0xFF8544C5;
			case 8: 0xFFCC6630;
			default: 0xFF2789B9;
		};
	}

	// =================================================================== pointer (mouse o touch)
	function ptrX():Float
	{
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			if (t != null && (t.pressed || t.justPressed || t.justReleased)) return t.screenX;
		#end
		return FlxG.mouse.screenX;
	}

	function ptrY():Float
	{
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			if (t != null && (t.pressed || t.justPressed || t.justReleased)) return t.screenY;
		#end
		return FlxG.mouse.screenY;
	}

	function ptrJustPressed():Bool
	{
		if (FlxG.mouse.justPressed) return true;
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			if (t != null && t.justPressed) return true;
		#end
		return false;
	}

	function ptrJustReleased():Bool
	{
		if (FlxG.mouse.justReleased) return true;
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			if (t != null && t.justReleased) return true;
		#end
		return false;
	}

	function ptrPressed():Bool
	{
		if (FlxG.mouse.pressed) return true;
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			if (t != null && t.pressed) return true;
		#end
		return false;
	}

	function inRect(px:Float, py:Float, x:Float, y:Float, w:Float, h:Float):Bool
		return px >= x && px < x + w && py >= y && py < y + h;

	function pressButtons(list:Array<Btn>, px:Float, py:Float):Bool
	{
		for (b in list)
		{
			if (b.bg.visible && inRect(px, py, b.bg.x, b.bg.y, b.bg.width, b.bg.height))
			{
				b.cb();
				return true;
			}
		}
		return false;
	}

	// =================================================================== categorias / toolbox
	function clearToolbox():Void
	{
		for (s in toolBgs) { remove(s, true); s.destroy(); }
		for (t in toolTexts) { remove(t, true); t.destroy(); }
		toolBgs = [];
		toolTexts = [];
	}

	function changeCategory(index:Int):Void
	{
		if (index < 0 || index >= CATEGORIES.length) return;
		selectedCategory = index;
		for (t in categoryButtons) t.color = (t.ID == index ? PURPLE : FlxColor.WHITE);
		clearToolbox();

		var startY:Float = 86 + CATEGORIES.length * 26 + 30;
		for (i in 0...BLOCKS[index].length)
		{
			var y:Float = startY + i * 30;
			if (y + 25 > FlxG.height - 8) break;
			var bg = new FlxSprite(9, y).makeGraphic(158, 25, categoryColor(index));
			bg.scrollFactor.set();
			add(bg);
			toolBgs.push(bg);
			var t = new FlxText(15, y + 5, 148, BLOCKS[index][i].name, 11);
			t.setFormat(uiFont, 11, FlxColor.WHITE, LEFT);
			t.antialiasing = true;
			t.scrollFactor.set();
			add(t);
			toolTexts.push(t);
		}
	}

	// =================================================================== bloques del workspace
	function addBlock(def:BlockDef):Void
	{
		var color:FlxColor = categoryColor(selectedCategory);
		var bg = new FlxSprite(wsX, wsTop).makeGraphic(Std.int(wsW), BLOCK_H, color);
		bg.scrollFactor.set();
		add(bg);
		var label = new FlxText(wsX + 8, wsTop + 7, wsW - 16, def.name, 11);
		label.setFormat(uiFont, 11, FlxColor.WHITE, LEFT);
		label.antialiasing = true;
		label.scrollFactor.set();
		add(label);

		var block:Block = {def: def, args: def.defs.copy(), color: color, bg: bg, label: label};
		blocks.push(block);
		refreshBlockLabel(block);

		// mantener el orden visual: la seleccion siempre queda detras de los bloques
		wsScroll = Math.max(0, blocks.length * BLOCK_STEP - (wsBottom - wsTop));
		layoutBlocks();
		selectBlock(blocks.length - 1);
		status("Added: " + def.name);
	}

	function refreshBlockLabel(b:Block):Void
	{
		var text:String = b.def.name;
		if (b.args.length > 0) text += "   [" + b.args.join(", ") + "]";
		if (text.length > 62) text = text.substr(0, 59) + "...";
		b.label.text = text;
	}

	function layoutBlocks():Void
	{
		var maxScroll:Float = Math.max(0, blocks.length * BLOCK_STEP - (wsBottom - wsTop));
		wsScroll = Math.max(0, Math.min(maxScroll, wsScroll));
		for (i in 0...blocks.length)
		{
			var b = blocks[i];
			var y:Float = wsTop + i * BLOCK_STEP - wsScroll;
			var show:Bool = (y >= wsTop - 2 && y + BLOCK_H <= wsBottom + 2);
			b.bg.visible = b.label.visible = show;
			b.bg.y = y;
			b.label.y = y + 7;
			// los eventos se muestran con un borde mas claro para distinguirlos de las acciones
			b.bg.alpha = b.def.event ? 1 : 0.88;
		}
		updateSelectionFrame();
	}

	function blockAt(px:Float, py:Float):Int
	{
		if (!inRect(px, py, wsX, wsTop, wsW, wsBottom - wsTop)) return -1;
		for (i in 0...blocks.length)
		{
			var b = blocks[i];
			if (b.bg.visible && inRect(px, py, b.bg.x, b.bg.y, b.bg.width, b.bg.height)) return i;
		}
		return -1;
	}

	function selectBlock(index:Int):Void
	{
		selBlock = index;
		selProp = -1;
		refreshProperties();
		updateSelectionFrame();
	}

	function moveBlock(dir:Int):Void
	{
		if (selBlock < 0 || selBlock >= blocks.length) { status("Select a block first."); return; }
		var target:Int = selBlock + dir;
		if (target < 0 || target >= blocks.length) return;
		var tmp = blocks[selBlock];
		blocks[selBlock] = blocks[target];
		blocks[target] = tmp;
		selBlock = target;
		layoutBlocks();
	}

	// =================================================================== objetos del preview (imagenes)
	function addPreviewObject(name:String, sprite:FlxSprite, asset:String = ""):Void
	{
		add(sprite);
		var label = new FlxText(sprite.x, sprite.y - 14, 180, name, 10);
		label.setFormat(uiFont, 10, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		label.antialiasing = true;
		label.scrollFactor.set();
		add(label);
		sprite.antialiasing = true;
		props.push({name: name, sprite: sprite, label: label, asset: asset, alpha: sprite.alpha, scale: sprite.scale.x});
		selProp = props.length - 1;
		selBlock = -1;
		refreshProperties();
		updateSelectionFrame();
	}

	function propAt(px:Float, py:Float):Int
	{
		if (!previewVisible) return -1;
		var i:Int = props.length - 1;
		while (i >= 0)
		{
			var s = props[i].sprite;
			if (inRect(px, py, s.x, s.y, s.width, s.height)) return i;
			i--;
		}
		return -1;
	}

	function scaleSelected(delta:Float):Void
	{
		if (selProp < 0 || selProp >= props.length) { status("Select an imported image first."); return; }
		var p = props[selProp];
		p.scale = Math.max(0.05, Math.min(8, p.scale + delta));
		p.sprite.scale.set(p.scale, p.scale);
		p.sprite.updateHitbox();
		refreshProperties();
		updateSelectionFrame();
	}

	function alphaSelected(delta:Float):Void
	{
		if (selProp < 0 || selProp >= props.length) { status("Select an imported image first."); return; }
		var p = props[selProp];
		p.alpha = Math.max(0, Math.min(1, p.alpha + delta));
		p.sprite.alpha = p.alpha;
		refreshProperties();
	}

	function deleteSelected():Void
	{
		if (selBlock >= 0 && selBlock < blocks.length)
		{
			var b = blocks.splice(selBlock, 1)[0];
			remove(b.bg, true); b.bg.destroy();
			remove(b.label, true); b.label.destroy();
			selBlock = -1;
			layoutBlocks();
			refreshProperties();
			status("Block removed.");
		}
		else if (selProp >= 0 && selProp < props.length)
		{
			var p = props.splice(selProp, 1)[0];
			remove(p.sprite, true); p.sprite.destroy();
			remove(p.label, true); p.label.destroy();
			selProp = -1;
			refreshProperties();
			updateSelectionFrame();
			status("Image removed.");
		}
		else status("Nothing selected.");
	}

	// =================================================================== propiedades
	function refreshProperties():Void
	{
		if (propertiesText == null) return;
		loadingInputs = true;
		for (i in 0...4)
		{
			argLabels[i].visible = false;
			argInputs[i].visible = argInputs[i].active = false;
		}

		if (selBlock >= 0 && selBlock < blocks.length)
		{
			var b = blocks[selBlock];
			propertiesText.text = "Block: " + b.def.name + (b.def.event ? "  (event)" : "") + "\nPosition: " + (selBlock + 1) + " / " + blocks.length;
			for (i in 0...b.def.labels.length)
			{
				if (i >= 4) break;
				argLabels[i].text = b.def.labels[i] + ":";
				argLabels[i].visible = true;
				argInputs[i].text = b.args[i];
				argInputs[i].visible = argInputs[i].active = true;
			}
			if (b.def.labels.length == 0 && !b.def.event)
				propertiesText.text += "\nThis block has no arguments.";
			if (b.def.event)
				propertiesText.text += "\nBlocks below it run inside this event.";
		}
		else if (selProp >= 0 && selProp < props.length)
		{
			var p = props[selProp];
			propertiesText.text = "Image: " + p.name + "\nX: " + Std.int(p.sprite.x - previewPanel.x) + "   Y: " + Std.int(p.sprite.y - previewPanel.y)
				+ "\nScale: " + roundTo(p.scale) + "   Alpha: " + roundTo(p.alpha)
				+ "\nDrag it in the preview, use the SCALE / ALPHA buttons.";
		}
		else
			propertiesText.text = "Nothing selected.\nTap a block in the workspace or an image in the preview.";
		loadingInputs = false;
	}

	function roundTo(v:Float):Float
		return Math.round(v * 100) / 100;

	function updateSelectionFrame():Void
	{
		if (selection == null) return;
		if (selBlock >= 0 && selBlock < blocks.length && blocks[selBlock].bg.visible)
		{
			var b = blocks[selBlock].bg;
			selection.setGraphicSize(Std.int(b.width + 4), Std.int(b.height + 4));
			selection.updateHitbox();
			selection.setPosition(b.x - 2, b.y - 2);
			selection.visible = true;
		}
		else if (selProp >= 0 && selProp < props.length && previewVisible)
		{
			var s = props[selProp].sprite;
			selection.setGraphicSize(Std.int(Math.max(4, s.width + 4)), Std.int(Math.max(4, s.height + 4)));
			selection.updateHitbox();
			selection.setPosition(s.x - 2, s.y - 2);
			selection.visible = true;
		}
		else selection.visible = false;
	}

	// =================================================================== header
	function togglePreview():Void
	{
		previewVisible = !previewVisible;
		previewPanel.visible = previewVisible;
		previewTitle.visible = previewVisible;
		for (p in props) p.sprite.visible = p.label.visible = previewVisible;
		updateSelectionFrame();
		status(previewVisible ? "Preview shown." : "Preview hidden.");
	}

	function toggleLanguage():Void
	{
		language = 1 - language;
		langBtn.txt.text = language == 0 ? "LANG: LUA" : "LANG: HSCRIPT";
		status(language == 0 ? "Exporting Lua (.lua)." : "Exporting HScript (.hx).");
	}

	function importImage():Void
	{
		if (file != null) return;
		#if mobile
		if (pickingImage) return;
		pickingImage = true;
		mobile.StageImageImport.pick(function(path:String)
		{
			pickingImage = false;
			try
			{
				var sprite = new FlxSprite(previewPanel.x + 20, previewPanel.y + 60);
				sprite.loadGraphic(path);
				fitImportedSprite(sprite);
				addPreviewObject(baseName(path), sprite, path);
				status("Image imported.");
			}
			catch (e:Dynamic) status("Could not load image: " + Std.string(e));
		}, function(message:String)
		{
			pickingImage = false;
			status("Import error: " + message);
		}, function()
		{
			pickingImage = false;
			status("Image selection cancelled.");
		});
		#else
		file = new FileReference();
		file.addEventListener(Event.SELECT, onImageSelected);
		file.addEventListener(Event.CANCEL, onImageCancelled);
		file.addEventListener(IOErrorEvent.IO_ERROR, onImageError);
		file.browse([new FileFilter("Images", "*.png;*.jpg;*.jpeg")]);
		#end
	}

	function fitImportedSprite(sprite:FlxSprite):Void
	{
		sprite.setGraphicSize(Std.int(Math.min(sprite.width, 150)));
		sprite.updateHitbox();
	}

	function baseName(path:String):String
	{
		var name:String = haxe.io.Path.withoutDirectory(path);
		return haxe.io.Path.withoutExtension(name);
	}

	#if !mobile
	var pickedName:String = "image";

	function onImageSelected(_):Void
	{
		if (file == null) return;
		pickedName = file.name != null ? haxe.io.Path.withoutExtension(file.name) : "image";
		file.removeEventListener(Event.SELECT, onImageSelected);
		file.addEventListener(Event.COMPLETE, onImageLoaded);
		file.load();
	}

	function onImageLoaded(_):Void
	{
		if (file == null) return;
		try
		{
			var bitmap = BitmapData.fromBytes(file.data);
			var sprite = new FlxSprite(previewPanel.x + 20, previewPanel.y + 60);
			sprite.loadGraphic(bitmap);
			fitImportedSprite(sprite);
			addPreviewObject(pickedName, sprite, pickedName);
			status("Image imported into preview.");
		}
		catch (e:Dynamic) status("Could not decode image: " + Std.string(e));
		cleanupFile();
	}

	function onImageCancelled(_):Void { cleanupFile(); status("Image selection cancelled."); }
	function onImageError(_):Void { cleanupFile(); status("Image import failed."); }

	function cleanupFile():Void
	{
		if (file == null) return;
		file.removeEventListener(Event.SELECT, onImageSelected);
		file.removeEventListener(Event.COMPLETE, onImageLoaded);
		file.removeEventListener(Event.CANCEL, onImageCancelled);
		file.removeEventListener(IOErrorEvent.IO_ERROR, onImageError);
		file = null;
	}
	#end

	// =================================================================== generacion de codigo
	function fill(template:String, args:Array<String>):String
	{
		var out:String = template;
		var i:Int = args.length;
		while (i >= 1)
		{
			out = out.split("$" + i).join(StringTools.trim(args[i - 1]));
			i--;
		}
		return out;
	}

	function pad(n:Int):String
	{
		var s:String = "";
		for (i in 0...n) s += "  ";
		return s;
	}

	function generate():String
	{
		var isLua:Bool = (language == 0);
		var handlers:Array<Handler> = [];
		var decls:Array<String> = [];

		function handlerFor(header:String):Handler
		{
			for (h in handlers)
				if (h.header == header) return h;
			var nh:Handler = {header: header, lines: [], indent: 0};
			handlers.push(nh);
			return nh;
		}

		// imagenes importadas -> onCreatePost, con coordenadas del juego (1280x720)
		if (props.length > 0)
		{
			var h = handlerFor("onCreatePost()");
			for (i in 0...props.length)
			{
				var p = props[i];
				var id:String = "studioImage" + i;
				var gx:Int = Std.int((p.sprite.x - previewPanel.x) / previewPanel.width * 1280);
				var gy:Int = Std.int((p.sprite.y - previewPanel.y) / previewPanel.height * 720);
				var img:String = baseName(p.asset.length > 0 ? p.asset : p.name);
				if (isLua)
				{
					h.lines.push("  -- Put " + img + ".png in your mod's images folder");
					h.lines.push("  makeLuaSprite('" + id + "', '" + img + "', " + gx + ", " + gy + ")");
					h.lines.push("  scaleObject('" + id + "', " + roundTo(p.scale) + ", " + roundTo(p.scale) + ")");
					h.lines.push("  setProperty('" + id + ".alpha', " + roundTo(p.alpha) + ")");
					h.lines.push("  setObjectCamera('" + id + "', 'camHUD')");
					h.lines.push("  addLuaSprite('" + id + "', true)");
				}
				else
				{
					if (!decls.contains(id)) decls.push(id);
					h.lines.push("  // Put " + img + ".png in your mod's images folder");
					h.lines.push("  " + id + " = new FlxSprite(" + gx + ", " + gy + ").loadGraphic(Paths.image('" + img + "'));");
					h.lines.push("  " + id + ".scale.set(" + roundTo(p.scale) + ", " + roundTo(p.scale) + ");");
					h.lines.push("  " + id + ".alpha = " + roundTo(p.alpha) + ";");
					h.lines.push("  " + id + ".cameras = [game.camHUD];");
					h.lines.push("  game.add(" + id + ");");
				}
			}
		}

		var cur:Handler = null;
		for (b in blocks)
		{
			var d = b.def;
			if (d.event)
			{
				cur = handlerFor(isLua ? d.lua : d.hx);
				continue;
			}
			// bloques sueltos antes del primer evento: van a onCreatePost
			if (cur == null) cur = handlerFor("onCreatePost()");

			if (d.decl && !isLua && b.args.length > 0)
			{
				var v:String = StringTools.trim(b.args[0]);
				if (v.length > 0 && !decls.contains(v)) decls.push(v);
			}

			var text:String = fill(isLua ? d.lua : d.hx, b.args);
			if (d.flow == "close" || d.flow == "else") cur.indent = Std.int(Math.max(0, cur.indent - 1));
			for (line in text.split("\n"))
				cur.lines.push(pad(cur.indent + 1) + line);
			if (d.flow == "open" || d.flow == "else") cur.indent++;
		}

		var out:String = isLua ? "-- Crystal Script Studio - generated Lua script\n\n" : "// Crystal Script Studio - generated HScript\n\n";
		for (v in decls) out += "var " + v + ";\n";
		if (decls.length > 0) out += "\n";

		for (h in handlers)
		{
			while (h.indent > 0)
			{
				h.indent--;
				h.lines.push(pad(h.indent + 1) + (isLua ? "end" : "}"));
			}
			if (isLua)
				out += "function " + h.header + "\n" + h.lines.join("\n") + "\nend\n\n";
			else
				out += "function " + h.header + "\n{\n" + h.lines.join("\n") + "\n}\n\n";
		}
		if (handlers.length == 0) out += isLua ? "-- Empty script: add some blocks first.\n" : "// Empty script: add some blocks first.\n";
		return out;
	}

	// =================================================================== vista del codigo
	function showCode():Void
	{
		if (codeVisible) return;
		codeVisible = true;
		codeString = generate();
		codeScroll = 0;
		codeBg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xF208070C);
		codeBg.scrollFactor.set();
		add(codeBg);
		codeText = new FlxText(24, 70, FlxG.width - 48, codeString, 12);
		codeText.setFormat(uiFont, 12, FlxColor.WHITE, LEFT);
		codeText.antialiasing = true;
		codeText.scrollFactor.set();
		add(codeText);
		var title = addText(24, 20, 400, language == 0 ? "GENERATED LUA" : "GENERATED HSCRIPT", 18, PURPLE);
		codeTitle = title;
		makeBtn(FlxG.width - 330, 14, 96, 34, "COPY", 12, copyCode, codeButtons);
		makeBtn(FlxG.width - 226, 14, 96, 34, "SAVE", 12, saveCode, codeButtons);
		makeBtn(FlxG.width - 122, 14, 96, 34, "CLOSE", 12, hideCode, codeButtons);
	}

	var codeTitle:FlxText;

	function copyCode():Void
	{
		try
		{
			lime.system.Clipboard.text = codeString;
			status("Script copied to the clipboard.");
		}
		catch (e:Dynamic) status("Could not copy: " + Std.string(e));
	}

	function saveCode():Void
	{
		if (saveRef != null) return;
		try
		{
			saveRef = new FileReference();
			saveRef.addEventListener(Event.COMPLETE, onSaved);
			saveRef.addEventListener(Event.CANCEL, onSaveEnded);
			saveRef.addEventListener(IOErrorEvent.IO_ERROR, onSaveEnded);
			saveRef.save(codeString, language == 0 ? "script.lua" : "script.hx");
		}
		catch (e:Dynamic)
		{
			saveRef = null;
			status("Could not save: " + Std.string(e));
		}
	}

	function onSaved(_):Void { status("Script saved."); releaseSaveRef(); }
	function onSaveEnded(_):Void { releaseSaveRef(); }

	function releaseSaveRef():Void
	{
		if (saveRef == null) return;
		saveRef.removeEventListener(Event.COMPLETE, onSaved);
		saveRef.removeEventListener(Event.CANCEL, onSaveEnded);
		saveRef.removeEventListener(IOErrorEvent.IO_ERROR, onSaveEnded);
		saveRef = null;
	}

	function hideCode():Void
	{
		if (!codeVisible) return;
		codeVisible = false;
		if (codeBg != null) { remove(codeBg, true); codeBg.destroy(); codeBg = null; }
		if (codeText != null) { remove(codeText, true); codeText.destroy(); codeText = null; }
		if (codeTitle != null) { remove(codeTitle, true); codeTitle.destroy(); codeTitle = null; }
		for (b in codeButtons)
		{
			remove(b.bg, true); b.bg.destroy();
			remove(b.txt, true); b.txt.destroy();
		}
		codeButtons = [];
	}

	function updateCode():Void
	{
		var px:Float = ptrX();
		var py:Float = ptrY();
		if (ptrJustPressed())
		{
			if (pressButtons(codeButtons, px, py)) return;
			codePressY = py;
			codePressScroll = codeScroll;
		}
		if (codeText == null) return;
		var maxScroll:Float = Math.max(0, codeText.height - (FlxG.height - 90));
		if (ptrPressed()) codeScroll = codePressScroll - (py - codePressY);
		if (FlxG.mouse.wheel != 0) codeScroll -= FlxG.mouse.wheel * 40;
		codeScroll = Math.max(0, Math.min(maxScroll, codeScroll));
		codeText.y = 70 - codeScroll;
		if (FlxG.keys.justPressed.ESCAPE) hideCode();
	}

	// =================================================================== update
	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (codeVisible)
		{
			updateCode();
			return;
		}

		var typing:Bool = (PsychUIInputText.focusOn != null);
		var px:Float = ptrX();
		var py:Float = ptrY();

		if (ptrJustPressed()) onPress(px, py);

		// arrastre de una imagen en el preview
		if (dragging && selProp >= 0 && selProp < props.length)
		{
			var p = props[selProp];
			if (ptrPressed())
			{
				p.sprite.x = px - dragOffsetX;
				p.sprite.y = py - dragOffsetY;
				p.label.x = p.sprite.x;
				p.label.y = p.sprite.y - 14;
				refreshProperties();
				updateSelectionFrame();
			}
			if (ptrJustReleased() || !ptrPressed()) dragging = false;
		}
		else dragging = false;

		// scroll del workspace (arrastrar o rueda del mouse)
		if (wsPressing)
		{
			if (ptrPressed())
			{
				if (Math.abs(py - wsPressY) > 10) wsDragging = true;
				if (wsDragging)
				{
					wsScroll = wsPressScroll - (py - wsPressY);
					layoutBlocks();
				}
			}
			if (ptrJustReleased() || !ptrPressed())
			{
				if (!wsDragging)
				{
					if (wsPressBlock >= 0 && wsPressBlock < blocks.length) selectBlock(wsPressBlock);
					else
					{
						selBlock = -1;
						selProp = -1;
						refreshProperties();
						updateSelectionFrame();
					}
				}
				wsPressing = false;
				wsDragging = false;
			}
		}
		if (FlxG.mouse.wheel != 0 && inRect(px, py, wsX, wsTop, wsW, wsBottom - wsTop))
		{
			wsScroll -= FlxG.mouse.wheel * BLOCK_STEP;
			layoutBlocks();
		}

		if (typing) return;

		// atajos de teclado (escritorio)
		if (selProp >= 0 && selProp < props.length)
		{
			var s = props[selProp].sprite;
			var moved:Bool = false;
			if (FlxG.keys.pressed.LEFT) { s.x -= 2; moved = true; }
			if (FlxG.keys.pressed.RIGHT) { s.x += 2; moved = true; }
			if (FlxG.keys.pressed.UP) { s.y -= 2; moved = true; }
			if (FlxG.keys.pressed.DOWN) { s.y += 2; moved = true; }
			if (FlxG.keys.justPressed.PLUS || FlxG.keys.justPressed.NUMPADPLUS) scaleSelected(0.1);
			if (FlxG.keys.justPressed.MINUS || FlxG.keys.justPressed.NUMPADMINUS) scaleSelected(-0.1);
			if (FlxG.keys.justPressed.LBRACKET) alphaSelected(-0.1);
			if (FlxG.keys.justPressed.RBRACKET) alphaSelected(0.1);
			if (moved)
			{
				props[selProp].label.x = s.x;
				props[selProp].label.y = s.y - 14;
				refreshProperties();
				updateSelectionFrame();
			}
		}
		else if (selBlock >= 0)
		{
			if (FlxG.keys.justPressed.UP) moveBlock(-1);
			if (FlxG.keys.justPressed.DOWN) moveBlock(1);
		}

		if (FlxG.keys.justPressed.DELETE || FlxG.keys.justPressed.BACKSPACE) deleteSelected();
		if (FlxG.keys.justPressed.ESCAPE || controls.BACK)
		{
			MusicBeatState.switchState(new MasterEditorMenu());
			return;
		}
	}

	function onPress(px:Float, py:Float):Void
	{
		if (pressButtons(buttons, px, py)) return;

		for (t in categoryButtons)
		{
			if (inRect(px, py, t.x - 4, t.y - 3, 168, t.height + 6))
			{
				changeCategory(t.ID);
				return;
			}
		}

		for (i in 0...toolBgs.length)
		{
			var b = toolBgs[i];
			if (inRect(px, py, b.x, b.y, b.width, b.height))
			{
				addBlock(BLOCKS[selectedCategory][i]);
				return;
			}
		}

		var pi:Int = propAt(px, py);
		if (pi >= 0)
		{
			selProp = pi;
			selBlock = -1;
			dragging = true;
			dragOffsetX = px - props[pi].sprite.x;
			dragOffsetY = py - props[pi].sprite.y;
			refreshProperties();
			updateSelectionFrame();
			return;
		}

		if (inRect(px, py, wsX, wsTop, wsW, wsBottom - wsTop))
		{
			wsPressing = true;
			wsDragging = false;
			wsPressY = py;
			wsPressScroll = wsScroll;
			wsPressBlock = blockAt(px, py);
		}
	}

	override function destroy():Void
	{
		#if !mobile
		cleanupFile();
		#end
		releaseSaveRef();
		FlxG.mouse.visible = false;
		super.destroy();
	}
}
