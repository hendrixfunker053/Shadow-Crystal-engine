package hendrix.hxc;

#if (HSCRIPT_ALLOWED && MODS_ALLOWED)
import crowplexus.iris.Iris;
import hendrix.hxc.HxcScript;
import sys.FileSystem;

using StringTools;

/**
 * Handler de scripts V-Slice (.hxc). Vive aparte del codigo que maneja los .hx/.lua de Psych.
 *
 *   HxcHandler.loadAll();                         // al activar/cambiar mods
 *   HxcHandler.dispatch('modules', 'onUpdate', [e]);
 *   HxcHandler.dispatchAll('onBeatHit', [e]);      // a todas las categorias activas
 *   HxcHandler.get('characters', 'bf-qt');         // script por id de archivo
 *
 * Categorias = primer subdirectorio dentro de `scripts/` (modules, songs, stages, characters,
 * weeks/levels, notekinds, events, notestyles, options, dialogue, sprite).
 */
class HxcHandler
{
	public static var scripts:Array<HxcScript> = [];
	static var byKey:Map<String, HxcScript> = [];
	static var globals:Map<String, Dynamic> = [];
	public static var enabled(get, never):Bool;
	static function get_enabled():Bool return true;

	/** Registra una variable global visible para todos los .hxc (p.ej. PlayState). */
	public static function expose(name:String, value:Dynamic):Void
	{
		globals.set(name, value);
		for (s in scripts) if (s.iris != null) s.iris.set(name, value);
	}

	@:allow(hendrix.hxc.HxcScript)
	static function exposeGlobals(iris:Iris):Void
	{
		for (k => v in globals) iris.set(k, v);
	}

	public static function clear():Void
	{
		for (s in scripts) s.destroy();
		scripts = [];
		byKey.clear();
	}

	public static function loadAll():Void
	{
		clear();
		for (mod in Mods.parseList().enabled)
		{
			var root:String = Paths.mods('$mod/scripts');
			if (!FileSystem.exists(root) || !FileSystem.isDirectory(root)) continue;
			scan(root, root, mod);
		}
		// orden por prioridad de Module (menor = antes)
		scripts.sort((a, b) -> (a.priority > b.priority ? 1 : (a.priority < b.priority ? -1 : 0)));
		trace('[HXC] ${scripts.length} scripts cargados');
	}

	static function scan(root:String, dir:String, mod:String):Void
	{
		for (f in FileSystem.readDirectory(dir))
		{
			var full:String = '$dir/$f';
			if (FileSystem.isDirectory(full)) { scan(root, full, mod); continue; }
			if (!f.endsWith('.hxc')) continue;
			var rel:String = full.substr(root.length + 1);
			var cat:String = rel.indexOf('/') > 0 ? rel.substr(0, rel.indexOf('/')) : 'modules';
			var s:HxcScript = new HxcScript(full, mod, cat);
			if (s.load())
			{
				scripts.push(s);
				var key:String = cat + ':' + f.substr(0, f.length - 4);
				byKey.set(key, s);
				if (s.base != null && s.base.id != '') byKey.set(cat + ':' + s.base.id, s);
			}
		}
	}

	public static function get(category:String, id:String):Null<HxcScript>
		return byKey.get('$category:$id');

	public static function inCategory(category:String):Array<HxcScript>
		return scripts.filter(s -> s.category == category);

	/** Llama `fn` en todos los scripts de una categoria (respetando el filtro de estado de Module). */
	public static function dispatch(category:String, fn:String, ?args:Array<Dynamic>):Void
	{
		for (s in scripts)
			if (s.category == category && stateAllowed(s)) s.call(fn, args);
	}

	public static function dispatchAll(fn:String, ?args:Array<Dynamic>):Void
	{
		for (s in scripts)
			if (stateAllowed(s)) s.call(fn, args);
	}

	static function stateAllowed(s:HxcScript):Bool
	{
		if (s.base == null || s.base.stateFilter == null) return true;
		return HxcBridge.matchesState(s.base.stateFilter);
	}
}
#end
