package backend.vslice;

class VSliceAlbumRegistry
{
	static var cache:Map<String, VSliceAlbumData> = new Map();

	public static function get(id:String):VSliceAlbumData
	{
		if (!VSliceRegistry.isSafeId(id)) return null;
		if (cache.exists(id)) return cache.get(id);
		var raw = VSliceRegistry.readRegistry('ui/freeplay/albums', id);
		if (raw == null) return null;
		var album = new VSliceAlbumData(id, raw);
		cache.set(id, album);
		return album;
	}

	public static function clearCache():Void cache = new Map();
}
