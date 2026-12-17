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

		// Los assets de V-Slice se llaman freeplayhard, freeplayeasy, etc. (en minúsculas),
		// pero Psych guarda las dificultades como "Hard", "Easy"... En Android el sistema de
		// archivos distingue mayúsculas, así que se prueba primero la versión en minúsculas.
		var ids:Array<String> = [];
		for (candidate in [diffId.toLowerCase(), diffId, diffId.toUpperCase()])
			if (candidate != null && candidate.length > 0 && ids.indexOf(candidate) == -1)
				ids.push(candidate);

		var atlasId:String = null;
		for (id in ids)
		{
			if (Paths.exists('images/freeplay/freeplayDifficulties/freeplay' + id + ".xml"))
			{
				atlasId = id;
				break;
			}
		}

		if (atlasId != null)
		{
			frames = Paths.getSparrowAtlas('freeplay/freeplayDifficulties/freeplay' + atlasId, false);
			animation.addByPrefix('idle', 'idle0', 24, true);
			widthOffset = (frames.frames[0].frame.width / 2) - 20; // Animated offset
			if (VsliceOptions.FLASHBANG)
				this.animation.play('idle');
		}
		else
		{
			for (id in ids)
			{
				tex = Paths.noGpuImage('freeplay/freeplayDifficulties/freeplay' + id);
				if (tex != null)
				{
					widthOffset = (tex.width / 2) - 20; // standard offset
					break;
				}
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
}
