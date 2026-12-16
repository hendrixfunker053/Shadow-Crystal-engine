package objects.loading;

import flixel.group.FlxSpriteGroup;
import flixel.math.FlxRect;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxColor;
import flxanimate.FlxAnimate;
import haxe.Json;

/**
 * Shared visual layer for song loading and Android asset extraction.
 * Keeping both screens on this component prevents their art/layout from drifting.
 */
class LoadingScreenVisuals extends FlxSpriteGroup
{
	public var runner:FlxSprite;
	public var standFill:FlxSprite;
	public var status:FlxText;
	public var detail:FlxText;
	var lastFillPct:Float = -1;

	/** @param showText true solo en la carga de archivos (CopyState); la carga entre canciones va sin texto. */
	public function new(showText:Bool = false)
	{
		super();

		var bg = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();
		add(bg);

		var standW:Int = Std.int(FlxG.height * 0.3375);
		var stand:FlxSprite = null;
		try
		{
			stand = new FlxSprite().loadGraphic(Paths.image('loading/mic-stand'));
			stand.antialiasing = true;
			stand.setGraphicSize(standW);
			stand.updateHitbox();
			stand.color = 0xFF333333;
			stand.x = FlxG.width - stand.width - FlxG.height * 0.27; // mas a la izquierda: BF/GF ya no se salen por el borde derecho
			// El borde inferior VISIBLE del stand queda al 90% de la altura (antes se pasaba de la pantalla y BF/GF salian cortados)
			stand.y = 0;
			stand.y = FlxG.height * 0.80 - measureStandBottom(stand);
			add(stand);

			standFill = new FlxSprite(stand.x, stand.y).loadGraphic(Paths.image('loading/mic-stand'));
			standFill.antialiasing = true;
			standFill.setGraphicSize(standW);
			standFill.updateHitbox();
			standFill.clipRect = new FlxRect(0, 0, 0, standFill.frameHeight);
			add(standFill);
		}
		catch (e:Dynamic)
		{
			trace('Loading screen mic stand unavailable: ' + Std.string(e));
		}

		var pick = pickLoadingCharacter();
		try
		{
			runner = new FlxSprite();
			runner.frames = Paths.getSparrowAtlas('loading/characters/${pick.id}/${pick.id}');
			runner.animation.addByPrefix('run', 'run', 24, true);
			runner.animation.play('run');
			runner.antialiasing = true;
			runner.scale.set(pick.scale, pick.scale);
			// Origen y offset en (0,0): cada pixel del frame se dibuja en x + px*escala, y + py*escala sin importar
			// el tamano de cada frame del atlas. Asi los pies de BF/GF quedan exactamente sobre el stand.
			runner.origin.set(0, 0);
			runner.offset.set(0, 0);
			var drawW:Float = runner.frameWidth * pick.scale;
			if (stand != null)
			{
				// Los frames del atlas traen margen transparente: se mide el borde inferior visible
				// (el punto mas bajo de toda la animacion) para que los pies queden sobre el stand.
				var feetBottom:Float = measureRunnerFeet(runner);
				var standTop:Float = measureStandTop(stand);
				runner.x = stand.x + (stand.width - drawW) / 2 + pick.offsetX;
				runner.y = standTop - feetBottom + pick.offsetY;
				// Nunca dejar que la cabeza se salga por arriba
				if (runner.y < FlxG.height * 0.02) runner.y = FlxG.height * 0.02;
				// ...ni por los lados
				var maxRight:Float = FlxG.width - FlxG.height * 0.03;
				if (runner.x + drawW > maxRight) runner.x = maxRight - drawW;
			}
			add(runner);
		}
		catch (e:Dynamic)
		{
			if (runner != null) runner.destroy();
			runner = null;
			trace('Loading screen runner unavailable: ' + Std.string(e));
		}

		var font:String = objects.quickpanel.QuickPanelButton.panelFont();
		var textSize:Int = Std.int(Math.max(22, FlxG.height * 0.04));
		status = new FlxText(FlxG.height * 0.05, FlxG.height * 0.9, FlxG.width * 0.6, '', textSize);
		status.setFormat(font, textSize, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		status.borderSize = 2;
		status.antialiasing = true;
		status.visible = showText;
		add(status);

		var detailSize:Int = Std.int(Math.max(14, FlxG.height * 0.022));
		detail = new FlxText(FlxG.height * 0.05, FlxG.height * 0.9 + textSize * 1.4, FlxG.width * 0.6, '', detailSize);
		detail.setFormat(font, detailSize, 0xFFB8B8B8, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		detail.borderSize = 1;
		detail.antialiasing = true;
		detail.visible = showText;
		add(detail);
	}


	/** Borde inferior (en px del sprite ya escalado) mas bajo de todos los frames de 'run'. */
	function measureRunnerFeet(spr:FlxSprite):Float
	{
		var fallback:Float = spr.height;
		try
		{
			var anim = spr.animation.getByName('run');
			if (anim == null) return fallback;
			var lowest:Float = 0;
			for (i in 0...anim.frames.length)
			{
				spr.animation.frameIndex = anim.frames[i];
				spr.updateFramePixels();
				var bmp = spr.framePixels;
				if (bmp == null) continue;
				var r = bmp.getColorBoundsRect(0xFF000000, 0x00000000, false);
				if (r.width <= 0) continue;
				// framePixels ya incluye el recorte del atlas (sourceSize): solo falta escalar
				var bottom:Float = (r.y + r.height) * spr.scale.y;
				if (bottom > lowest) lowest = bottom;
			}
			spr.animation.play('run', true);
			return lowest > 0 ? lowest : fallback;
		}
		catch (e:Dynamic)
		{
			return fallback;
		}
	}

	/** Distancia (px de pantalla, desde spr.y) hasta el borde inferior visible del stand. */
	function measureStandBottom(spr:FlxSprite):Float
	{
		try
		{
			var r = spr.pixels.getColorBoundsRect(0xFF000000, 0x00000000, false);
			if (r.width <= 0) return spr.height;
			return (r.y + r.height) * spr.scale.y;
		}
		catch (e:Dynamic)
		{
			return spr.height;
		}
	}

	/** Y (pantalla) del borde superior visible del stand, ignorando el margen transparente. */
	function measureStandTop(spr:FlxSprite):Float
	{
		try
		{
			var bmp = spr.pixels;
			var r = bmp.getColorBoundsRect(0xFF000000, 0x00000000, false);
			if (r.width <= 0) return spr.y;
			return spr.y + r.y * spr.scale.y;
		}
		catch (e:Dynamic)
		{
			return spr.y;
		}
	}

	function pickLoadingCharacter():{id:String, scale:Float, offsetX:Float, offsetY:Float}
	{
		var pool:Array<{id:String, scale:Float, offsetX:Float, offsetY:Float, weight:Float}> = [];
		var total:Float = 0;
		for (id in ['bf', 'gf'])
		{
			var data:Dynamic = {offsets: [0, 0], scale: 0.38, weight: 1};
			try
			{
				var raw:String = Paths.getTextFromFile('images/loading/characters/$id/$id.json');
				if (raw != null) data = Json.parse(raw);
			}
			catch (e:Dynamic) {}
			if (data == null) data = {offsets: [0, 0], scale: 0.38, weight: 1};
			var weight:Float = data.weight == null ? 1 : Math.max(0, data.weight);
			var scale:Float = data.scale == null ? 0.38 : data.scale;
			var offsetX:Float = 0;
			var offsetY:Float = 0;
			var offsets:Dynamic = data.offsets;
			if (Std.isOfType(offsets, Array))
			{
				var values:Array<Dynamic> = cast offsets;
				if (values.length > 0 && values[0] != null) offsetX = Std.parseFloat(Std.string(values[0]));
				if (values.length > 1 && values[1] != null) offsetY = Std.parseFloat(Std.string(values[1]));
			}
			if (weight <= 0) continue;
			total += weight;
			pool.push({id: id, scale: scale, offsetX: offsetX, offsetY: offsetY, weight: weight});
		}
		if (pool.length == 0) return {id: 'bf', scale: 0.38, offsetX: 0, offsetY: 0};
		var roll:Float = FlxG.random.float(0, total);
		for (item in pool)
		{
			roll -= item.weight;
			if (roll <= 0) return {id: item.id, scale: item.scale, offsetX: item.offsetX, offsetY: item.offsetY};
		}
		return {id: pool[0].id, scale: pool[0].scale, offsetX: pool[0].offsetX, offsetY: pool[0].offsetY};
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		// El cambio de frame puede recentrar el origen: se fuerza de nuevo para que no "flote" ni se hunda.
		if (runner != null)
		{
			runner.origin.set(0, 0);
			runner.offset.set(0, 0);
		}
	}

	public function setProgress(percent:Float):Void
	{
		var pct:Float = FlxMath.bound(percent, 0, 1);
		if (standFill == null || pct == lastFillPct) return;
		lastFillPct = pct;
		standFill.clipRect = new FlxRect(0, 0, standFill.frameWidth * pct, standFill.frameHeight);
	}

	public function setDetails(statusText:String, detailText:String):Void
	{
		if (status != null) status.text = statusText == null ? '' : statusText;
		if (detail != null) detail.text = detailText == null ? '' : detailText;
	}
}
