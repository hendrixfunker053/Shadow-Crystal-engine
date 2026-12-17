package hendrix.hxc;

#if (HSCRIPT_ALLOWED && MODS_ALLOWED)
import backend.WeekData;
import crowplexus.iris.Iris;
import hendrix.hxc.HxcHandler;
import hendrix.hxc.HxcScript;

/**
 * Clases "falsas" con el nombre de las de V-Slice. Los imports funkin.* se eliminan en el
 * preprocesador y estos shims se exponen como variables del script, asi `{state: PlayState}`,
 * `ModuleHandler.getModule(...)` y `PlayStatePlaylist.isStoryMode` funcionan en .hxc.
 */
class HxcBridge
{
	/** Registra todos los shims en una instancia de Iris. */
	public static function install(iris:Iris):Void
	{
		iris.set('ModuleHandler', HxcModuleHandler);
		iris.set('PlayStatePlaylist', HxcPlaylist);
		iris.set('PlayState', HxcPlayState);
		iris.set('StoryMenuState', HxcStoryMenuState);
		iris.set('FreeplayState', HxcFreeplayState);
		iris.set('Constants', HxcConstants);
		iris.set('FlxG', HxcFlxG);
	}

	/** ¿El estado actual (o su substate) coincide con el shim usado en `{state: X}`? */
	public static function matchesState(shim:Dynamic):Bool
	{
		var names:Array<String> = Reflect.field(shim, 'CLASSES');
		if (names == null) return true;
		var cur:Dynamic = flixel.FlxG.state;
		for (o in [cur, cur != null ? cur.subState : null])
		{
			if (o == null) continue;
			var n:String = Type.getClassName(Type.getClass(o));
			if (names.contains(n)) return true;
		}
		return false;
	}

	/**
	 * Mueve semanas de Psych para que queden justo despues de `after` (usado por MoveCollabWeek).
	 * Trabaja sobre WeekData.weeksList; el menu debe reconstruirse luego (StoryMenuState.hxcReorder).
	 */
	public static function moveWeeksAfter(weeks:Array<String>, after:String):Bool
	{
		var list:Array<String> = WeekData.weeksList;
		var moving:Array<String> = list.filter(w -> weeks.contains(w));
		if (moving.length == 0 || list.indexOf(after) < 0) return false;
		for (w in moving) list.remove(w);
		var at:Int = list.indexOf(after) + 1;
		for (i => w in moving) list.insert(at + i, w);
		return true;
	}
}

class HxcModuleHandler
{
	public static function getModule(id:String):Dynamic
	{
		for (s in HxcHandler.inCategory('modules'))
			if (s.base != null && s.base.id == id) return s.iris != null ? new HxcScriptView(s) : null;
		return null;
	}
	public static function getAllModules():Array<Dynamic>
		return [for (s in HxcHandler.inCategory('modules')) new HxcScriptView(s)];
}

/** Permite leer/escribir variables de otro script (`getModule('X').curSelected`). */
class HxcScriptView
{
	var s:HxcScript;
	public function new(s:HxcScript) this.s = s;
	public function resolve(name:String):Dynamic return s.iris.get(name);
	public function call(fn:String, ?args:Array<Dynamic>):Dynamic return s.call(fn, args);
}

class HxcPlaylist
{
	public static var isStoryMode(get, never):Bool;
	static function get_isStoryMode():Bool return states.PlayState.isStoryMode;
	public static var campaignId(get, never):String;
	static function get_campaignId():String
	{
		var w:Array<String> = WeekData.weeksList;
		var i:Int = states.PlayState.storyWeek;
		return (i >= 0 && i < w.length) ? w[i] : '';
	}
	public static var playlistSongIds(get, never):Array<String>;
	static function get_playlistSongIds():Array<String> return states.PlayState.storyPlaylist;
}

class HxcPlayState
{
	public static final CLASSES:Array<String> = ['states.PlayState'];
	public static var instance(get, never):Dynamic;
	static function get_instance():Dynamic return states.PlayState.instance;
	public static var isStoryMode(get, never):Bool;
	static function get_isStoryMode():Bool return states.PlayState.isStoryMode;
}

class HxcStoryMenuState
{
	public static final CLASSES:Array<String> = ['states.StoryMenuState', 'states.OldStoryMenuState'];
}

class HxcFreeplayState
{
	public static final CLASSES:Array<String> = ['states.FreeplayState', 'hendrix.vslice.freeplay.FreeplayState'];
}

class HxcConstants
{
	public static final DEFAULT_VARIATION:String = 'default';
	public static final DEFAULT_DIFFICULTY:String = 'normal';
}

/**
 * Proxy de FlxG para scripts. `FlxG.state` devuelve un adaptador del StoryMenuState de Psych
 * (con `levelList`, `updateData`, `buildLevelTitles`, `changeLevel`) cuando el estado es el menu de story.
 */
class HxcFlxG
{
	public static var state(get, never):Dynamic;
	static function get_state():Dynamic
	{
		var s:Dynamic = flixel.FlxG.state;
		if (Std.isOfType(s, states.StoryMenuState)) return new HxcStoryAdapter(cast s);
		return s;
	}
	public static var sound(get, never):Dynamic;
	static function get_sound() return flixel.FlxG.sound;
	public static var signals(get, never):Dynamic;
	static function get_signals() return flixel.FlxG.signals;
	public static var camera(get, never):Dynamic;
	static function get_camera() return flixel.FlxG.camera;
	public static var width(get, never):Int;
	static function get_width() return flixel.FlxG.width;
	public static var height(get, never):Int;
	static function get_height() return flixel.FlxG.height;
	public static var random(get, never):Dynamic;
	static function get_random() return flixel.FlxG.random;
	public static var save(get, never):Dynamic;
	static function get_save() return flixel.FlxG.save;
	public static var keys(get, never):Dynamic;
	static function get_keys() return flixel.FlxG.keys;
	public static function switchState(s:Dynamic) backend.MusicBeatState.switchState(s);
}

/** Vista del menu de story de Psych con la API que usan los modulos V-Slice. */
class HxcStoryAdapter
{
	var st:states.StoryMenuState;
	public var levelList(get, never):Array<String>;
	public var subState(get, never):Dynamic;
	public function new(st:states.StoryMenuState) this.st = st;
	function get_levelList():Array<String> return WeekData.weeksList; // referencia viva
	function get_subState():Dynamic return st.subState;
	public function updateData():Void {}
	public function buildLevelTitles():Void {}
	/** Aplica el nuevo orden de WeekData.weeksList al menu ya construido. */
	public function changeLevel(?n:Int):Void st.hxcReorder();
	public function resolve(name:String):Dynamic return Reflect.getProperty(st, name);
}
#end
