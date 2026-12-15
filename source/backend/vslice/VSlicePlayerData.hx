package backend.vslice;

/** Psych-side model of the parts of V-Slice PlayerData used by the menus. */
class VSlicePlayerData
{
	public var id:String;
	public var name:String = 'Unknown';
	public var ownedChars:Array<String> = [];
	public var showUnownedChars:Bool = false;
	public var unlocked:Bool = true;
	public var freeplayStyle:String = 'bf';
	public var freeplayDJ:Dynamic;
	public var charSelect:Dynamic;

	public function new(id:String, raw:Dynamic)
	{
		this.id = id;
		name = VSliceRegistry.getString(raw, 'name', id);
		showUnownedChars = VSliceRegistry.getBool(raw, 'showUnownedChars', false);
		unlocked = VSliceRegistry.getBool(raw, 'unlocked', true);
		freeplayStyle = VSliceRegistry.getString(raw, 'freeplayStyle', id == 'pico' ? 'pico' : 'bf');
		freeplayDJ = raw == null ? null : Reflect.field(raw, 'freeplayDJ');
		charSelect = raw == null ? null : Reflect.field(raw, 'charSelect');

		var owned:Dynamic = raw == null ? null : Reflect.field(raw, 'ownedChars');
		if (Std.isOfType(owned, Array))
			for (character in (cast owned:Array<Dynamic>))
				if (character != null && !ownedChars.contains(Std.string(character))) ownedChars.push(Std.string(character));
		if (ownedChars.length == 0) ownedChars.push(id);
	}

	public function hasCharacter(characterId:String):Bool
	{
		return characterId != null && ownedChars.contains(characterId);
	}

	public function getCharacterSelectPosition():Int
	{
		return VSliceRegistry.getInt(charSelect, 'position', -1);
	}

	public function getCompanionAsset():String
	{
		var gf:Dynamic = charSelect == null ? null : Reflect.field(charSelect, 'gf');
		return VSliceRegistry.getString(gf, 'assetPath', id == 'pico' ? 'charSelect/neneChill' : 'charSelect/gfChill');
	}
}
