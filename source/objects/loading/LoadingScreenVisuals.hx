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

	public function new()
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
			stand.antialiasing = ClientPrefs.data.antialiasing;
			stand.setGraphicSize(standW);
			stand.updateHitbox();
			stand.color = 0xFF333333;
			stand.x = FlxG.width - stand.width - FlxG.height * 0.065;
			stand.y = FlxG.height * 0.852;
			add(stand);

			standFill = new FlxSprite(stand.x, stand.y).loadGraphic(Paths.image('loading/mic-stand'));
			standFill.antialiasing = ClientPrefs.data.antialiasing;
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
			runner.antialiasing = ClientPrefs.data.antialiasing;
			runner.scale.set(pick.scale, pick.scale);
			runner.updateHitbox();
			if (stand != null)
			{
				runner.x = stand.x + (stand.width - runner.width) / 2 + pick.offsetX;
				runner.y = stand.y - runner.height - FlxG.height * 0.012 + pick.offsetY;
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
		status = new FlxText(40, FlxG.height * 0.72, FlxG.width - 80, '', 26);
		status.setFormat(font, 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		status.borderSize = 2;
		status.visible = false; // The between-song loading screen has no overlay text.
		add(status);

		detail = new FlxText(FlxG.width * 0.1, FlxG.height * 0.77, FlxG.width * 0.8, '', 15);
		detail.setFormat(font, 15, 0xFFB8B8B8, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		detail.borderSize = 1;
		detail.visible = false;
		add(detail);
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
