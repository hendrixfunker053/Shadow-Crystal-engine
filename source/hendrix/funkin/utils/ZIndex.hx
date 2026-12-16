package hendrix.funkin.utils;

import flixel.FlxBasic;
import haxe.ds.WeakMap;

/**
 * El fork de Flixel de P-Slice anade `zIndex` a FlxBasic; Shadow Crystal usa Flixel 6.2.0 oficial, que no lo tiene.
 * Este helper guarda el z-index aparte (por objeto, sin retener memoria) y lo usa SortUtil.byZIndex.
 * Uso: ZIndex.set(obj, 10) / ZIndex.get(obj).
 */
class ZIndex
{
	static var values:WeakMap<FlxBasic, Int> = new WeakMap<FlxBasic, Int>();

	public static inline function get(obj:FlxBasic):Int
	{
		if (obj == null) return 0;
		var v:Null<Int> = values.get(obj);
		return v == null ? 0 : v;
	}

	public static inline function set(obj:FlxBasic, value:Int):Int
	{
		if (obj != null) values.set(obj, value);
		return value;
	}
}
