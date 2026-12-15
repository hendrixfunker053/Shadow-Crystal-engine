package backend.vslice;

import flixel.math.FlxMath;

/** V-Slice's data/<song>/metadata.json fields with Psych-safe defaults. */
class VSliceFreeplayMeta
{
	public var exists:Bool = false;
	public var songRating:Int = -1;
	public var allowNewTag:Bool = false;
	public var allowErectVariants:Bool = false;
	public var freeplayPrevStart:Float = 0;
	public var freeplayPrevEnd:Float = 0.2;
	public var freeplaySongLength:Float = 1;
	public var freeplayCharacter:String = '';
	public var albumId:String = '';
	public var altInstrumentalSongs:String = '';
	public var freeplayWeekName:String = '';

	public function new(?raw:Dynamic)
	{
		if (raw == null) return;
		exists = true;
		songRating = VSliceRegistry.getInt(raw, 'songRating', -1);
		allowNewTag = VSliceRegistry.getBool(raw, 'allowNewTag', false);
		allowErectVariants = VSliceRegistry.getBool(raw, 'allowErectVariants', false);
		freeplayPrevStart = VSliceRegistry.getFloat(raw, 'freeplayPrevStart', 0);
		freeplayPrevEnd = VSliceRegistry.getFloat(raw, 'freeplayPrevEnd', 0.2);
		freeplaySongLength = VSliceRegistry.getFloat(raw, 'freeplaySongLength', 1);
		freeplayCharacter = VSliceRegistry.getString(raw, 'freeplayCharacter');
		albumId = VSliceRegistry.getString(raw, 'albumId');
		altInstrumentalSongs = VSliceRegistry.getString(raw, 'altInstrumentalSongs');
		freeplayWeekName = VSliceRegistry.getString(raw, 'freeplayWeekName');
	}

	public static function get(songId:String):VSliceFreeplayMeta
	{
		var id = Paths.formatToSongPath(songId);
		var raw = VSliceRegistry.readJson('data/$id/metadata.json');
		return new VSliceFreeplayMeta(raw);
	}

	public function previewStartRatio():Float
	{
		return freeplaySongLength <= 0 ? 0 : FlxMath.bound(freeplayPrevStart / freeplaySongLength, 0, 1);
	}

	public function previewEndRatio():Float
	{
		return freeplaySongLength <= 0 ? 1 : FlxMath.bound(freeplayPrevEnd / freeplaySongLength, 0, 1);
	}
}
