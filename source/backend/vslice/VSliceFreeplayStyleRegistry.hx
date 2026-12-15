package backend.vslice;

class VSliceFreeplayStyleRegistry
{
	static var cache:Map<String, VSliceFreeplayStyleData> = new Map();

	public static function get(id:String):VSliceFreeplayStyleData
	{
		if (!VSliceRegistry.isSafeId(id)) return null;
		if (cache.exists(id)) return cache.get(id);
		var raw = VSliceRegistry.readRegistry('ui/freeplay/styles', id);
		if (raw == null) return null;
		var style = new VSliceFreeplayStyleData(id, raw);
		cache.set(id, style);
		return style;
	}

	public static function clearCache():Void cache = new Map();
}
