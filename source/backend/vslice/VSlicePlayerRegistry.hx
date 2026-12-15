package backend.vslice;

class VSlicePlayerRegistry
{
	static var cache:Map<String, VSlicePlayerData> = new Map();

	public static function get(id:String):VSlicePlayerData
	{
		if (!VSliceRegistry.isSafeId(id)) return null;
		if (cache.exists(id)) return cache.get(id);
		var raw = VSliceRegistry.readRegistry('players', id);
		if (raw == null) return null;
		var player = new VSlicePlayerData(id, raw);
		cache.set(id, player);
		return player;
	}

	public static function listEntryIds():Array<String>
	{
		return VSliceRegistry.listIds('players', ['bf', 'pico']);
	}

	public static function listCharacterSelectPlayers():Array<VSlicePlayerData>
	{
		var players:Array<VSlicePlayerData> = [];
		for (id in listEntryIds())
		{
			var player = get(id);
			if (player != null && player.charSelect != null && player.unlocked)
				players.push(player);
		}
		players.sort(function(a, b)
		{
			var pa = a.getCharacterSelectPosition();
			var pb = b.getCharacterSelectPosition();
			if (pa == pb) return Reflect.compare(a.id, b.id);
			if (pa < 0) return 1;
			if (pb < 0) return -1;
			return pa - pb;
		});
		return players;
	}

	public static function clearCache():Void cache = new Map();
}
