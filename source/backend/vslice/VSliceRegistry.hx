package backend.vslice;

import haxe.Json;
#if (sys && MODS_ALLOWED)
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Small Psych-native reader for the V-Slice registry convention.
 * Registry files are resolved through Paths so normal mod priority is kept.
 */
class VSliceRegistry
{
	public static function readJson(path:String):Dynamic
	{
		if (path == null || path.length == 0) return null;
		try
		{
			var raw:String = null;
			#if (sys && MODS_ALLOWED)
			// Paths.getTextFromFile only checks the current mod. Registry data can
			// also live in globally-enabled mods, so resolve those explicitly in
			// the same priority order used by Psych's mod loader.
			var modRoots:Array<String> = [];
			if (Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
				modRoots.push(Mods.currentModDirectory);
			for (mod in Mods.getGlobalMods()) if (mod != null && mod.length > 0 && !modRoots.contains(mod)) modRoots.push(mod);
			for (mod in modRoots)
			{
				var candidate:String = Paths.mods(mod + '/' + path);
				if (FileSystem.exists(candidate) && !FileSystem.isDirectory(candidate))
				{
					raw = File.getContent(candidate);
					break;
				}
			}
			#end
			if (raw == null) raw = Paths.getTextFromFile(path);
			if (raw == null || StringTools.trim(raw).length == 0) return null;
			return Json.parse(raw);
		}
		catch (e:Dynamic)
		{
			trace('V-Slice registry: unable to read $path: ' + Std.string(e));
			return null;
		}
	}

	public static function readRegistry(registryPath:String, id:String):Dynamic
	{
		if (!isSafeId(id)) return null;
		return readJson('registry/$registryPath/$id.json');
	}

	public static function isSafeId(id:String):Bool
	{
		return id != null && id.length > 0 && id.indexOf('..') < 0
			&& id.indexOf('/') < 0 && id.indexOf('\\') < 0;
	}

	/**
	 * List IDs from enabled mod folders and packaged base registries.
	 * BF/Pico are always seeded because the built-in registry is compiled with
	 * the game, even on targets where directory enumeration is unavailable.
	 */
	public static function listIds(registryPath:String, ?defaults:Array<String>):Array<String>
	{
		var result:Array<String> = defaults == null ? [] : defaults.copy();
		#if (sys && MODS_ALLOWED)
		var roots:Array<String> = [];
		if (Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			roots.push(Paths.mods(Mods.currentModDirectory + '/registry/' + registryPath));
		for (mod in Mods.getGlobalMods())
			roots.push(Paths.mods(mod + '/registry/' + registryPath));
		roots.push(Paths.mods('registry/' + registryPath));
		roots.push('assets/shared/registry/' + registryPath);
		roots.push('assets/base_game/shared/registry/' + registryPath);
		for (root in roots)
		{
			try
			{
				if (!FileSystem.exists(root) || !FileSystem.isDirectory(root)) continue;
				for (file in FileSystem.readDirectory(root))
				{
					if (!StringTools.endsWith(file.toLowerCase(), '.json')) continue;
					var id = file.substr(0, file.length - 5);
					if (isSafeId(id) && !result.contains(id)) result.push(id);
				}
			}
			catch (e:Dynamic) trace('V-Slice registry: cannot enumerate $root: ' + Std.string(e));
		}
		#end
		result.sort(function(a:String, b:String) return Reflect.compare(a.toLowerCase(), b.toLowerCase()));
		return result;
	}

	public static function getString(data:Dynamic, field:String, fallback:String = ''):String
	{
		if (data == null) return fallback;
		var value:Dynamic = Reflect.field(data, field);
		return value == null ? fallback : Std.string(value);
	}

	public static function getBool(data:Dynamic, field:String, fallback:Bool = false):Bool
	{
		if (data == null) return fallback;
		var value:Dynamic = Reflect.field(data, field);
		return value == null ? fallback : value == true;
	}

	public static function getInt(data:Dynamic, field:String, fallback:Int = 0):Int
	{
		if (data == null) return fallback;
		var value:Dynamic = Reflect.field(data, field);
		return value == null ? fallback : Std.int(value);
	}

	public static function getFloat(data:Dynamic, field:String, fallback:Float = 0):Float
	{
		if (data == null) return fallback;
		var value:Dynamic = Reflect.field(data, field);
		return value == null ? fallback : value;
	}
}
