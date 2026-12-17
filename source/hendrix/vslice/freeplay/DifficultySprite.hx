package hendrix.vslice.freeplay;

import hendrix.compatibility.VsliceOptions;
import flixel.graphics.FlxGraphic;
import hendrix.compatibility.funkin.FunkinPath as Paths;

/**
 * The sprite for the difficulty
 */
class DifficultySprite extends FlxSprite
{
	/**
	 * The difficulty id which this sprite represents.
	 */
	public var difficultyId:String;

	public var hasValidTexture = true;
	public var difficultyColor:FlxColor;
	public var widthOffset:Float = 0;

	public function new(diffId:String)
	{
		super();
		difficultyId = diffId;

		var tex:FlxGraphic = null;

		// Busca el sprite en la lista REAL de assets, sin importar mayusculas ni si es atlas (.xml) o imagen (.png).
		// Asi funciona con freeplayhard / freeplayHard / freeplayHARD, y deja un trace con lo que encontro.
		var found:{key:String, atlas:Bool} = findAsset(diffId);
		var ids:Array<String> = [diffId.toLowerCase(), diffId];
		var atlasId:String = null;
		if (found != null && found.atlas) atlasId = found.key;

		if (atlasId != null)
		{
			frames = Paths.getSparrowAtlas(atlasId, false);
			animation.addByPrefix('idle', 'idle0', 24, true);
			widthOffset = (frames.frames[0].frame.width / 2) - 20; // Animated offset
			if (VsliceOptions.FLASHBANG)
				this.animation.play('idle');
		}
		else
		{
			if (found != null && !found.atlas)
			{
				tex = Paths.noGpuImage(found.key);
				if (tex != null) widthOffset = (tex.width / 2) - 20; // standard offset
			}

			if (tex == null)
			{
				for (id in ids)
				{
					tex = Paths.noGpuImage('menudifficulties/' + id);
					if (tex != null)
					{
						widthOffset = (tex.width / 2) - 80; // story texture offset
						break;
					}
				}
			}

			if (tex == null)
			{
				var grpFallbackDifficulty = new FlxText(70, 90, 250, difficultyId);
				grpFallbackDifficulty.setFormat("VCR OSD Mono", 60, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				grpFallbackDifficulty.borderSize = 2;
				@:privateAccess
				grpFallbackDifficulty.regenGraphic();
				@:privateAccess
				tex = grpFallbackDifficulty.graphic;
				widthOffset = (tex.width / 2) - 55; // text offset
			}

			this.loadGraphic(tex);
		}

		try
		{
			difficultyColor = hasValidTexture ? CoolUtil.dominantColor(this) : FlxColor.GRAY;
		}
		catch (x)
		{
			trace('Failed to get prime color for $diffId: ${x.message}');
			difficultyColor = FlxColor.GRAY;
		}
		x = -((width / 2) - 106);
	}

	/**
	 * Replica DifficultySprite de V-Slice: busca images/freeplay/freeplay<id> (directo en freeplay/, no en
	 * una subcarpeta) y, si no existe, va quitando sufijos del id ("hard-pico" -> "hard").
	 * Compara ignorando mayusculas y acepta atlas (.xml) o imagen (.png). Devuelve la key sin "images/" ni extension.
	 */
	static function findAsset(diffId:String):Null<{key:String, atlas:Bool}>
	{
		// base (minusculas) -> {ruta real sin extension, atlas?}; el atlas tiene prioridad sobre la imagen
		var table:Map<String, {key:String, atlas:Bool}> = [];
		try
		{
			for (a in openfl.utils.Assets.list())
			{
				var low:String = a.toLowerCase();
				var at:Int = low.indexOf('images/freeplay/');
				if (at < 0 || low.length < 5) continue;
				var ext:String = low.substr(low.length - 4);
				if (ext != '.xml' && ext != '.png') continue;
				var base:String = low.substring(low.lastIndexOf('/') + 1, low.length - 4);
				if (base.indexOf('freeplay') != 0) continue;
				var rel:String = a.substring(at + 'images/'.length, a.length - 4);
				var prev = table.get(base);
				if (prev == null || (ext == '.xml' && !prev.atlas)) table.set(base, {key: rel, atlas: ext == '.xml'});
			}
		}
		catch (e:Dynamic) { trace('[DifficultySprite] no se pudo listar assets: ' + e); }

		var id:String = diffId.toLowerCase();
		while (true)
		{
			var hit = table.get('freeplay' + id);
			if (hit != null) { trace('[DifficultySprite] ' + diffId + ' -> ' + hit.key); return hit; }
			var parts:Array<String> = id.split('-');
			parts.pop();
			if (parts.length == 0) break;
			id = parts.join('-');
		}
		trace('[DifficultySprite] ' + diffId + ' -> NO ENCONTRADO (usa sprite de story)');
		return null;
	}
}
