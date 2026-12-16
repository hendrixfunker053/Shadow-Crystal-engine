package hendrix.compatibility.funkin;

import openfl.media.Sound;
import openfl.utils.AssetType;

/**
 * Audio of the V-Slice menus: takes it from the vslice_assets submodule
 * (packaged under sounds/vslice and music/vslice). A mod file with the same name
 * still wins, and Psych's own file is the fallback.
 */
class VsliceAssets
{
	// Returns the key, like FunkinPath.sound(): FunkinSound loads it
	public static function sound(key:String):String
		return resolve('sounds', key);

	public static function music(key:String):Sound
		return Paths.music(resolve('music', key));

	static function resolve(folder:String, key:String):String
	{
		var file:String = '$key.${Paths.SOUND_EXT}';
		#if MODS_ALLOWED
		if (sys.FileSystem.exists(Paths.modFolders('$folder/$file'))) return key;
		#end
		return Paths.fileExists('$folder/vslice/$file', AssetType.SOUND) ? 'vslice/$key' : key;
	}
}
