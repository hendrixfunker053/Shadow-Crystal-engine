package objects.vslice;
import flxanimate.FlxAnimate;

import flixel.FlxSprite;
import flixel.addons.display.FlxBackdrop;
import flixel.group.FlxSpriteGroup;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxAxes;
import openfl.display.BlendMode;

/**
 * Psych-native port of the V-Slice Freeplay backing card, with the V-Slice
 * Boyfriend/Pico treatments. All textures are loaded from the vslice_assets
 * submodule through Project.xml; no source assets are copied or modified.
 */
class VSliceBackingCard extends FlxSpriteGroup
{
	public var characterId:String;
	public var pinkBack:FlxSprite;
	public var cardGlow:FlxSprite;
	public var confirmGlow:FlxSprite;
	public var confirmGlow2:FlxSprite;
	public var confirmTextGlow:FlxSprite;

	var orangeBand:FlxSprite;
	var orangeBandEnd:FlxSprite;
	var yeah:FlxAnimate;
	var marquee:Array<BGScrollingText> = [];
	var picoBack:FlxBackdrop;
	var picoLower:FlxBackdrop;
	var picoMiddle:FlxBackdrop;
	var picoTop:FlxBackdrop;
	var picoBlueBar:FlxSprite;
	var picoGlow:FlxSprite;
	var picoGlowDark:FlxSprite;
	var picoConfirm:FlxAnimate;
	var bfGlow:FlxSprite;
	var bfGlowDark:FlxSprite;
	var revealed:Bool = false;

	public function new(characterId:String, ?djData:Dynamic)
	{
		super();
		this.characterId = characterId == null ? 'bf' : characterId;

		pinkBack = new FlxSprite().loadGraphic(Paths.image('freeplay/pinkBack'));
		pinkBack.setGraphicSize(Std.int(FlxG.width / 1.5));
		pinkBack.updateHitbox();
		pinkBack.x = -pinkBack.width;
		pinkBack.color = this.characterId == 'pico' ? 0xFF98A2F3 : 0xFFFFD4E9;

		cardGlow = new FlxSprite(-30, -30).loadGraphic(Paths.image('freeplay/cardGlow'));
		cardGlow.setGraphicSize(Std.int(FlxG.width / 1.5));
		cardGlow.updateHitbox();
		cardGlow.blend = BlendMode.ADD;
		cardGlow.visible = false;

		confirmGlow = new FlxSprite((FlxG.width / 1.5 * 0.44) - 30, 240).loadGraphic(Paths.image('freeplay/confirmGlow'));
		confirmGlow.setGraphicSize(Std.int(confirmGlow.width * 0.82));
		confirmGlow.updateHitbox();
		confirmGlow.blend = BlendMode.ADD;
		confirmGlow.visible = false;

		confirmGlow2 = new FlxSprite(confirmGlow.x, confirmGlow.y).loadGraphic(Paths.image('freeplay/confirmGlow2'));
		confirmGlow2.setGraphicSize(Std.int(confirmGlow2.width * 0.82));
		confirmGlow2.updateHitbox();
		confirmGlow2.blend = BlendMode.ADD;
		confirmGlow2.visible = false;

		confirmTextGlow = new FlxSprite((FlxG.width / 1.5 * 0.44) - 8, 115).loadGraphic(Paths.image('freeplay/glowingText'));
		confirmTextGlow.setGraphicSize(Std.int(confirmTextGlow.width * 0.82));
		confirmTextGlow.updateHitbox();
		confirmTextGlow.blend = BlendMode.ADD;
		confirmTextGlow.visible = false;

		orangeBand = new FlxSprite(84, 440).makeGraphic(Std.int(FlxG.width / 1.5), 75, 0xFFFEDA00);
		orangeBandEnd = new FlxSprite(0, 440).makeGraphic(100, 75, 0xFFFFD400);

		add(pinkBack);
		add(orangeBand);
		add(orangeBandEnd);
		add(confirmGlow2);
		add(confirmGlow);
		add(confirmTextGlow);

		yeah = new FlxAnimate();
		try
		{
			Paths.loadAnimateAtlas(yeah, 'freeplay/backing-text-yeah');
			yeah.x = FlxG.width * 0.26;
			yeah.y = FlxG.height * 0.45;
			yeah.visible = false;
			add(yeah);
		}
		catch (e:Dynamic)
		{
			yeah.destroy();
			yeah = null;
			trace('V-Slice backing text atlas unavailable: ' + Std.string(e));
		}

		if (this.characterId == 'pico') initPicoCard(); else initBoyfriendCard(djData);
		add(cardGlow);

		FlxTween.tween(pinkBack, {x: 0}, 0.6, {ease: FlxEase.quartOut});
		FlxTween.tween(cardGlow, {alpha: 0}, 0.1);
	}

	function registryText(data:Dynamic, field:String, fallback:String):String
	{
		if (data == null) return fallback;
		var value:Dynamic = Reflect.field(data, field);
		return value == null || Std.string(value).length == 0 ? fallback : Std.string(value);
	}

	function initBoyfriendCard(?djData:Dynamic):Void
	{
		// V-Slice player metadata owns the three text lines. If a custom player
		// omits them, retain the canonical BF backing-card copy.
		var topLine:String = registryText(djData, 'text2', 'HOT BLOODED IN MORE WAYS THAN ONE');
		var middleLine:String = registryText(djData, 'text1', characterId.toUpperCase());
		var bottomLine:String = registryText(djData, 'text3', 'PROTECT YO NUTS');
		var lines:Array<BGScrollingText> = [
			new BGScrollingText(0, 160, topLine, FlxG.width, true, 43),
			new BGScrollingText(0, 220, middleLine, FlxG.width * 0.5, false, 60),
			new BGScrollingText(0, 285, bottomLine, FlxG.width, true, 43),
			new BGScrollingText(0, 335, middleLine, FlxG.width * 0.5, false, 60),
			new BGScrollingText(0, 397, topLine, FlxG.width, true, 43),
			new BGScrollingText(0, 450, middleLine, FlxG.width * 0.5, false, 60)
		];
		for (i in 0...lines.length)
		{
			var txt = lines[i];
			txt.color = (i == 0 || i == 4) ? 0xFFFFF383 : (i == 1 || i == 3 || i == 5) ? 0xFFFF9963 : FlxColor.WHITE;
			txt.scrollSpeed = (i == 0 || i == 4) ? 6.8 : (i == 2 ? 3.5 : -3.8);
			txt.visible = false;
			marquee.push(txt);
			add(txt);
		}
		bfGlowDark = new FlxSprite(-300, 330).loadGraphic(Paths.image('freeplay/beatglow'));
		bfGlowDark.blend = BlendMode.MULTIPLY;
		bfGlowDark.visible = false;
		bfGlow = new FlxSprite(-300, 330).loadGraphic(Paths.image('freeplay/beatglow'));
		bfGlow.blend = BlendMode.ADD;
		bfGlow.visible = false;
		add(bfGlowDark);
		add(bfGlow);
	}

	function initPicoCard():Void
	{
		picoBack = new FlxBackdrop(Paths.image('freeplay/backingCards/pico/lowerLoop'), FlxAxes.X, 20);
		picoBack.setPosition(0, 190);
		picoBack.flipX = true;
		picoBack.alpha = 0.39;
		picoBack.velocity.x = 110;
		add(picoBack);

		picoLower = new FlxBackdrop(Paths.image('freeplay/backingCards/pico/lowerLoop'), FlxAxes.X, 20);
		picoLower.setPosition(0, 405);
		picoLower.velocity.x = -110;
		add(picoLower);

		var blueGraphic = Paths.image('freeplay/backingCards/pico/blueBar');
		picoBlueBar = new FlxSprite(-10, 239).loadGraphic(blueGraphic);
		picoBlueBar.setGraphicSize(Std.int(FlxG.width * 0.55));
		picoBlueBar.updateHitbox();
		picoBlueBar.blend = BlendMode.MULTIPLY;
		picoBlueBar.alpha = 0.4;
		add(picoBlueBar);

		picoTop = new FlxBackdrop(null, FlxAxes.X, 20);
		picoTop.setPosition(0, 80);
		picoTop.velocity.x = -220;
		picoTop.frames = Paths.getSparrowAtlas('freeplay/backingCards/pico/topLoop');
		picoTop.animation.addByPrefix('uzi', 'uzi info', 24, false);
		picoTop.animation.addByPrefix('sniper', 'sniper info', 24, false);
		picoTop.animation.addByPrefix('rocket launcher', 'rocket launcher info', 24, false);
		picoTop.animation.addByPrefix('rifle', 'rifle info', 24, false);
		picoTop.animation.addByPrefix('base', 'base', 24, false);
		picoTop.animation.play('base');
		add(picoTop);

		picoMiddle = new FlxBackdrop(Paths.image('freeplay/backingCards/pico/middleLoop'), FlxAxes.X, 15);
		picoMiddle.setPosition(0, 346);
		picoMiddle.velocity.x = 220;
		add(picoMiddle);

		picoGlowDark = new FlxSprite(-300, 330).loadGraphic(Paths.image('freeplay/backingCards/pico/glow'));
		picoGlowDark.blend = BlendMode.MULTIPLY;
		picoGlow = new FlxSprite((FlxG.width / 1.5 * 0.44) - 300, 330).loadGraphic(Paths.image('freeplay/backingCards/pico/glow'));
		picoGlow.blend = BlendMode.ADD;
		add(picoGlowDark);
		add(picoGlow);

		for (spr in [picoBack, picoLower, picoBlueBar, picoTop, picoMiddle, picoGlowDark, picoGlow]) spr.visible = false;
		picoConfirm = new FlxAnimate();
		try
		{
			Paths.loadAnimateAtlas(picoConfirm, 'freeplay/backingCards/pico/pico-confirm');
			picoConfirm.x = 5;
			picoConfirm.y = 55;
			picoConfirm.visible = false;
			add(picoConfirm);
		}
		catch (e:Dynamic) { picoConfirm.destroy(); picoConfirm = null; trace('Pico confirm atlas unavailable: ' + Std.string(e)); }
	}

	public function introDone():Void
	{
		revealed = true;
		if (characterId == 'pico')
		{
			pinkBack.color = 0xFF98A2F3;
			for (spr in [picoBack, picoLower, picoBlueBar, picoTop, picoMiddle, picoGlowDark, picoGlow]) spr.visible = true;
			cardGlow.visible = true;
		}
		else
		{
			pinkBack.color = 0xFFFFD863;
			for (txt in marquee) txt.visible = true;
			bfGlowDark.visible = bfGlow.visible = true;
		}
		FlxTween.tween(cardGlow, {alpha: 0, "scale.x": 1.2, "scale.y": 1.2}, 0.45, {ease: FlxEase.sineOut});
	}

	public function beatHit(beat:Int):Void
	{
		if (!revealed) return;
		var glow = characterId == 'pico' ? picoGlow : bfGlow;
		var dark = characterId == 'pico' ? picoGlowDark : bfGlowDark;
		if (glow == null || dark == null) return;
		var freq = 1;
		if (Conductor.bpm >= 140) freq = 2;
		if (Conductor.bpm >= 200) freq = 4;
		if (Conductor.bpm >= 280) freq = 8;
		if (beat % freq != 0) return;
		FlxTween.cancelTweensOf(glow);
		FlxTween.cancelTweensOf(dark);
		glow.alpha = characterId == 'pico' ? 1 : 0.8;
		dark.alpha = 0;
		FlxTween.tween(glow, {alpha: 0}, 16 / 24, {ease: FlxEase.quartOut});
		FlxTween.tween(dark, {alpha: characterId == 'pico' ? 1 : 0.6}, 18 / 24, {ease: FlxEase.quartOut});
	}

	public function confirm():Void
	{
		for (txt in marquee) txt.visible = false;
		if (characterId == 'pico' && picoConfirm != null)
		{
			picoConfirm.visible = true;
			try picoConfirm.anim.play('', true) catch (e:Dynamic) {}
		}
		if (characterId == 'pico')
		{
			if (picoBlueBar != null) picoBlueBar.visible = false;
			if (picoBack != null) picoBack.visible = false;
			if (picoLower != null) picoLower.visible = false;
			if (picoTop != null) picoTop.visible = false;
			if (picoMiddle != null) picoMiddle.visible = false;
			if (picoGlow != null) picoGlow.visible = false;
			if (picoGlowDark != null) picoGlowDark.visible = false;
		}
		else
		{
			if (bfGlow != null) bfGlow.visible = false;
			if (bfGlowDark != null) bfGlowDark.visible = false;
		}

		FlxTween.color(pinkBack, 0.33, pinkBack.color, 0xFF171831, {ease: FlxEase.quadOut});
		orangeBand.visible = orangeBandEnd.visible = false;
		confirmGlow.visible = confirmGlow2.visible = true;
		confirmGlow.alpha = 0;
		confirmGlow2.alpha = 0;
		FlxTween.tween(confirmGlow2, {alpha: 0.5}, 0.33, {
			ease: FlxEase.quadOut,
			onComplete: function(_)
			{
				confirmGlow2.alpha = 0.6;
				confirmGlow.alpha = 1;
				confirmTextGlow.visible = true;
				confirmTextGlow.alpha = 1;
				FlxTween.tween(confirmTextGlow, {alpha: 0.4}, 0.5);
				FlxTween.tween(confirmGlow, {alpha: 0}, 0.5);
			}
		});
		if (yeah != null)
		{
			yeah.visible = true;
			try yeah.anim.play('', true) catch (e:Dynamic) {}
		}
	}

	public function enterCharSelect():Void
	{
		for (txt in marquee) FlxTween.tween(txt, {scrollSpeed: 0}, 0.8, {ease: FlxEase.sineIn});
		for (backdrop in [picoBack, picoLower, picoTop, picoMiddle])
			if (backdrop != null) FlxTween.tween(backdrop.velocity, {x: 0}, 0.8, {ease: FlxEase.sineIn});
	}

	public function disappear():Void
	{
		FlxTween.color(pinkBack, 0.25, pinkBack.color, 0xFFFFD0D5, {ease: FlxEase.quadOut});
		cardGlow.visible = true;
		cardGlow.alpha = 1;
		cardGlow.scale.set(1, 1);
		FlxTween.tween(cardGlow, {alpha: 0, "scale.x": 1.2, "scale.y": 1.2}, 0.25, {ease: FlxEase.sineOut});
		orangeBand.visible = orangeBandEnd.visible = false;
	}

	override public function destroy():Void
	{
		FlxTween.cancelTweensOf(pinkBack);
		super.destroy();
	}
}
