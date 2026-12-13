package states.editors.content;

import haxe.Json;
import flixel.tweens.FlxEase;

/**
 * Tipos de evento de camara soportados por el Camera Editor.
 * Son los mismos que ya entiende `backend.vslice.VSliceEvents` (FocusCamera, ZoomCamera, SetCameraBop).
 */
class CamEventType
{
	public static inline var FOCUS:String = 'FocusCamera';
	public static inline var ZOOM:String = 'ZoomCamera';
	public static inline var BOP:String = 'SetCameraBop';

	public static final ALL:Array<String> = [FOCUS, ZOOM, BOP];

	public static function label(type:String):String
	{
		return switch(type)
		{
			case 'FocusCamera': 'Focus Camera';
			case 'ZoomCamera': 'Zoom Camera';
			case 'SetCameraBop': 'Set Camera Bop';
			default: type;
		}
	}

	/** Colores personalizados por tipo de evento (los edita el panel Style del Camera Editor). */
	public static var overrides:Map<String, FlxColor> = new Map<String, FlxColor>();

	public static function setColor(type:String, color:FlxColor)
		overrides.set(type, color);

	public static function resetColors()
		overrides.clear();

	public static function color(type:String):FlxColor
	{
		if(overrides.exists(type)) return overrides.get(type);
		return switch(type)
		{
			case 'FocusCamera': 0xFF3D8BFF;
			case 'ZoomCamera': 0xFF3DD16F;
			case 'SetCameraBop': 0xFFFFA63D;
			default: 0xFF999999;
		}
	}
}

/**
 * Un evento de camara dentro de la linea de tiempo.
 * `duration` esta en steps (igual que V-Slice); `time` en milisegundos.
 */
class CamEvent
{
	public static final EASES:Array<String> = [
		'CLASSIC', 'INSTANT', 'linear',
		'quadIn', 'quadOut', 'quadInOut',
		'cubeIn', 'cubeOut', 'cubeInOut',
		'quartIn', 'quartOut', 'quartInOut',
		'quintIn', 'quintOut', 'quintInOut',
		'sineIn', 'sineOut', 'sineInOut',
		'expoIn', 'expoOut', 'expoInOut',
		'circIn', 'circOut', 'circInOut',
		'backIn', 'backOut', 'backInOut',
		'bounceIn', 'bounceOut', 'bounceInOut',
		'elasticIn', 'elasticOut', 'elasticInOut',
		'smoothStepIn', 'smoothStepOut', 'smoothStepInOut',
		'smootherStepIn', 'smootherStepOut', 'smootherStepInOut'
	];

	/** Eases validos para ZoomCamera (CLASSIC solo existe en FocusCamera). */
	public static final ZOOM_EASES:Array<String> = [for (e in EASES) if (e != 'CLASSIC') e];

	public static final FOCUS_TARGETS:Array<String> = ['Boyfriend', 'Opponent', 'Girlfriend', 'Position (no character)'];

	public var type:String;
	public var time:Float;
	public var layer:Int;

	// FocusCamera
	public var char:Int = 0; // -1 = posicion absoluta, 0 = bf, 1 = dad, 2 = gf
	public var x:Float = 0;
	public var y:Float = 0;

	// FocusCamera / ZoomCamera
	public var duration:Float = 4;
	public var ease:String = 'CLASSIC';

	// ZoomCamera
	public var zoom:Float = 1;
	public var mode:String = 'direct'; // 'direct' | 'stage'

	// SetCameraBop
	public var intensity:Float = 1;

	public function new(type:String, time:Float, layer:Int = 0)
	{
		this.type = type;
		this.time = time;
		this.layer = layer;
		if(type == CamEventType.ZOOM) ease = 'quadInOut';
	}

	/** Si el evento ocupa tiempo en la linea (se puede redimensionar). */
	public function hasDuration():Bool
	{
		switch(type)
		{
			case 'FocusCamera': return ease != 'CLASSIC' && ease != 'INSTANT';
			case 'ZoomCamera': return ease != 'INSTANT';
			default: return false;
		}
	}

	/** Duracion en milisegundos usando el step actual (stepMs). */
	public inline function durationMs(stepMs:Float):Float
		return hasDuration() ? Math.max(0, duration) * stepMs : 0;

	public function clone():CamEvent
	{
		var c:CamEvent = new CamEvent(type, time, layer);
		c.char = char;
		c.x = x;
		c.y = y;
		c.duration = duration;
		c.ease = ease;
		c.zoom = zoom;
		c.mode = mode;
		c.intensity = intensity;
		return c;
	}

	public function toObject():Dynamic
	{
		var o:Dynamic = {t: time, e: type, layer: layer};
		switch(type)
		{
			case 'FocusCamera':
				o.char = char;
				o.x = x;
				o.y = y;
				o.duration = duration;
				o.ease = ease;
			case 'ZoomCamera':
				o.zoom = zoom;
				o.mode = mode;
				o.duration = duration;
				o.ease = ease;
			case 'SetCameraBop':
				o.intensity = intensity;
		}
		return o;
	}

	public static function fromObject(o:Dynamic):CamEvent
	{
		if(o == null || o.e == null) return null;
		var ev:CamEvent = new CamEvent(Std.string(o.e), o.t != null ? o.t : 0, o.layer != null ? Std.int(o.layer) : 0);
		if(o.char != null) ev.char = Std.int(o.char);
		if(o.x != null) ev.x = o.x;
		if(o.y != null) ev.y = o.y;
		if(o.duration != null) ev.duration = o.duration;
		if(o.ease != null) ev.ease = Std.string(o.ease);
		if(o.zoom != null) ev.zoom = o.zoom;
		if(o.mode != null) ev.mode = Std.string(o.mode);
		if(o.intensity != null) ev.intensity = o.intensity;
		return ev;
	}

	public static function getEase(name:String):Float->Float
	{
		if(name == null || name == 'CLASSIC' || name == 'INSTANT' || name == 'linear') return FlxEase.linear;
		var f:Dynamic = Reflect.field(FlxEase, name);
		return (f != null) ? f : FlxEase.linear;
	}

	public static function sortByTime(a:CamEvent, b:CamEvent):Int
	{
		if(a.time == b.time) return a.layer - b.layer;
		return a.time < b.time ? -1 : 1;
	}
}

/**
 * Convierte la lista de eventos a un script Lua para `data/<cancion>/` (y viceversa).
 *
 * El Lua generado es 100% funcional por si solo (usa las funciones normales de Psych/Shadow Crystal) y
 * lleva un bloque de comentario con el JSON de los eventos para que el editor pueda volver a abrirlo.
 */
class CameraEditorLua
{
	public static inline var FILE_NAME:String = 'camera_events.lua';
	static inline var DATA_OPEN:String = '--[=[CAMERA_EDITOR_DATA';
	static inline var DATA_CLOSE:String = ']=]';

	static function num(v:Float):String
	{
		if(Math.isNaN(v) || !Math.isFinite(v)) return '0';
		return Std.string(Math.round(v * 10000) / 10000);
	}

	static function str(s:String):String
		return "'" + s.split('\\').join('\\\\').split("'").join("\\'") + "'";

	/**
	 * @param stepMsAt funcion que devuelve cuantos ms dura un step en el momento indicado (para soportar cambios de BPM)
	 */
	public static function build(events:Array<CamEvent>, layers:Array<String>, songName:String, stepMsAt:Float->Float, ?layerColors:Array<String>, ?layerMuted:Array<Bool>):String
	{
		var sorted:Array<CamEvent> = events.copy();
		sorted.sort(CamEvent.sortByTime);
		var muted:Array<Bool> = (layerMuted != null) ? layerMuted : [];
		// los eventos de capas silenciadas se guardan en el JSON del editor pero NO se exportan al juego
		var active:Array<CamEvent> = [for (e in sorted) if(!(e.layer >= 0 && e.layer < muted.length && muted[e.layer])) e];

		var data:Dynamic = {
			version: 1,
			song: songName,
			layers: layers,
			layerColors: (layerColors != null) ? layerColors : [],
			layerMuted: muted,
			events: [for (e in sorted) e.toObject()]
		};
		var json:String = Json.stringify(data, null, '  ');
		// Seguridad: el cierre del bloque no puede aparecer dentro del JSON.
		json = json.split(DATA_CLOSE).join(']= ]');

		var b:StringBuf = new StringBuf();
		b.add('-- ============================================================\n');
		b.add('--  Shadow Crystal Engine - Camera Editor\n');
		b.add('--  Song: $songName\n');
		b.add('--  Archivo generado. Abrelo desde el Camera Editor para seguir editando.\n');
		b.add('-- ============================================================\n');
		b.add(DATA_OPEN + '\n' + json + '\n' + DATA_CLOSE + '\n\n');

		b.add('local CAM_EVENTS = {\n');
		for (ev in active)
		{
			var stepMs:Float = stepMsAt(ev.time);
			var sec:Float = ev.durationMs(stepMs) / 1000;
			var line:String = '\t{t = ${num(ev.time)}, e = ${str(ev.type)}';
			switch(ev.type)
			{
				case 'FocusCamera':
					line += ', char = ${ev.char}, x = ${num(ev.x)}, y = ${num(ev.y)}, sec = ${num(sec)}, ease = ${str(ev.ease)}';
				case 'ZoomCamera':
					line += ', zoom = ${num(ev.zoom)}, mode = ${str(ev.mode)}, sec = ${num(sec)}, ease = ${str(ev.ease)}';
				case 'SetCameraBop':
					line += ', intensity = ${num(ev.intensity)}';
			}
			b.add(line + '},\n');
		}
		b.add('}\n\n');

		b.add(RUNTIME);
		return b.toString();
	}

	/** Lee el bloque de datos de un .lua generado por el editor. Devuelve null si no tiene. */
	public static function parse(content:String):{events:Array<CamEvent>, layers:Array<String>, layerColors:Array<String>, layerMuted:Array<Bool>}
	{
		var start:Int = content.indexOf(DATA_OPEN);
		if(start < 0) return null;
		start += DATA_OPEN.length;
		var end:Int = content.indexOf('\n' + DATA_CLOSE, start);
		if(end < 0) return null;

		try
		{
			var data:Dynamic = Json.parse(content.substring(start, end));
			var events:Array<CamEvent> = [];
			var rawEvents:Array<Dynamic> = data.events;
			if(rawEvents != null)
			{
				for (raw in rawEvents)
				{
					var ev:CamEvent = CamEvent.fromObject(raw);
					if(ev != null && CamEventType.ALL.contains(ev.type)) events.push(ev);
				}
			}

			var layers:Array<String> = [];
			var rawLayers:Array<Dynamic> = data.layers;
			if(rawLayers != null) for (l in rawLayers) layers.push(Std.string(l));
			var colors:Array<String> = [];
			var rawColors:Array<Dynamic> = data.layerColors;
			if(rawColors != null) for (c in rawColors) colors.push(Std.string(c));
			var muted:Array<Bool> = [];
			var rawMuted:Array<Dynamic> = data.layerMuted;
			if(rawMuted != null) for (m in rawMuted) muted.push(m == true);
			return {events: events, layers: layers, layerColors: colors, layerMuted: muted};
		}
		catch(e:Dynamic)
		{
			trace('Error parsing camera editor lua: $e');
		}
		return null;
	}

	static final RUNTIME:String = "local nextEvent = 1
local stageZoom = 1

local function applyBop(ev)
	setProperty('camZoomingMult', ev.intensity or 1)
end

local function applyZoom(ev)
	local rate = playbackRate or 1
	local target = ev.zoom
	if ev.mode == 'stage' then target = ev.zoom * stageZoom end

	if ev.ease == 'INSTANT' or (ev.sec or 0) <= 0 then
		setProperty('defaultCamZoom', target)
		if ev.mode == 'direct' then setProperty('camGame.zoom', target) end
	else
		startTween('camEditorZoom', 'game', {defaultCamZoom = target}, ev.sec / rate, {ease = ev.ease})
	end
end

local function applyFocus(ev)
	local rate = playbackRate or 1
	local startX = getProperty('camFollow.x')
	local startY = getProperty('camFollow.y')
	local targetX = ev.x
	local targetY = ev.y

	if ev.char >= 0 then
		if ev.char == 2 then
			callMethod('moveCameraToGirlfriend')
		else
			callMethod('moveCamera', {ev.char == 1})
		end
		targetX = getProperty('camFollow.x') + ev.x
		targetY = getProperty('camFollow.y') + ev.y
	end

	if ev.ease == 'CLASSIC' then
		-- La camara se acerca sola con su velocidad normal (camera_speed del stage).
		triggerEvent('Camera Follow Pos', tostring(targetX), tostring(targetY))
	elseif ev.ease == 'INSTANT' or (ev.sec or 0) <= 0 then
		triggerEvent('Camera Follow Pos', tostring(targetX), tostring(targetY))
		setProperty('camFollow.x', targetX)
		setProperty('camFollow.y', targetY)
		callMethod('camGame.snapToTarget')
	else
		setProperty('camFollow.x', startX)
		setProperty('camFollow.y', startY)
		triggerEvent('Camera Follow Pos', tostring(startX), tostring(startY))
		startTween('camEditorFocus', 'camFollow', {x = targetX, y = targetY}, ev.sec / rate, {ease = ev.ease})
	end
end

local function runEvent(ev)
	if ev.e == 'FocusCamera' then applyFocus(ev)
	elseif ev.e == 'ZoomCamera' then applyZoom(ev)
	elseif ev.e == 'SetCameraBop' then applyBop(ev) end
end

function onCreatePost()
	stageZoom = getProperty('defaultCamZoom')
	nextEvent = 1
end

function onUpdate(elapsed)
	local pos = getSongPosition()

	-- Si la cancion se reinicio (o se salto hacia atras), volvemos a empezar la lista.
	if nextEvent > 1 and CAM_EVENTS[nextEvent - 1] and pos < CAM_EVENTS[nextEvent - 1].t - 100 then
		nextEvent = 1
		for i = 1, #CAM_EVENTS do
			if CAM_EVENTS[i].t > pos then break end
			nextEvent = i + 1
		end
	end

	while CAM_EVENTS[nextEvent] and pos >= CAM_EVENTS[nextEvent].t do
		runEvent(CAM_EVENTS[nextEvent])
		nextEvent = nextEvent + 1
	end
end
";
}
