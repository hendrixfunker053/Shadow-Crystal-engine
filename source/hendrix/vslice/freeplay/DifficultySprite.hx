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
		// En Android los archivos distinguen mayusculas: el id es "hard" pero el asset puede ser
		// freeplayHard / freeplayhard. Se prueban todas las variantes antes de caer al sprite de story.
		var resolved:String = resolveId(diffId);
		if (Paths.exists('images/freeplay/freeplayDifficulties/freeplay' + resolved + ".xml"))
		{
			frames = Paths.getSparrowAtlas('freeplay/freeplayDifficulties/freeplay' + resolved,false);
			animation.addByPrefix('idle', 'idle0', 24, true);
			widthOffset = (frames.frames[0].frame.width / 2) - 20; // Animated offset
			if (VsliceOptions.FLASHBANG)
				this.animation.play('idle');
		}
		else
		{
			tex = Paths.exists('images/freeplay/freeplayDifficulties/freeplay' + resolved + '.png')
				? Paths.noGpuImage('freeplay/freeplayDifficulties/freeplay' + resolved) : null;
			if (tex != null) widthOffset = (tex.width / 2) - 20; // standard offset
			if (tex == null)
			{
				tex = Paths.noGpuImage('menudifficulties/' + diffId);
				if (tex != null)
					widthOffset = (tex.width / 2) - 80; // story texture offset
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

	/** Devuelve la variante de mayusculas del id que realmente existe en disco (o el id tal cual). */
	static function resolveId(id:String):String
	{
		var cap:String = id.charAt(0).toUpperCase() + id.substr(1).toLowerCase();
		for (c in [id, id.toLowerCase(), cap, id.toUpperCase()])
		{
			var base:String = 'images/freeplay/freeplayDifficulties/freeplay' + c;
			if (Paths.exists(base + '.xml') || Paths.exists(base + '.png')) return c;
		}
		return id;
	}
}
