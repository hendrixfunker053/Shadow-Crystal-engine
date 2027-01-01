package objects.loading;

import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;

/**
 * Pantalla de copia de archivos con el estilo "estereo" del preloader de Shadow Slice.
 * Basada en funkin.ui.transition.preload.FunkinPreloader (The Funkin' Crew, Apache 2.0).
 * Misma API que LoadingScreenVisuals.
 */
class FileCopyVisuals extends FlxSpriteGroup
{
	static inline var GREEN:Int = 0xFFA4FF11;
	static inline var PIECES:Int = 16;

	var status:FlxText;
	var detail:FlxText;
	var percentText:FlxText;
	var pieces:Array<FlxSprite> = [];
	var indeterminate:Bool = true;
	var sweep:Float = 0;

	public function new()
	{
		super();
		var w:Float = FlxG.width;
		var h:Float = FlxG.height;

		box(0, 0, w, h, 0xFF000000);
		box(0, h * 0.669, w, 2, GREEN).alpha = 0.6;
		box(0, h * 0.702, w, 2, GREEN).alpha = 0.6;

		var slot:Float = w / PIECES;
		for (i in 0...PIECES)
		{
			var piece = box(i * slot, h * 0.679, slot - 7, h * 0.014, GREEN);
			piece.alpha = 0.1;
			pieces.push(piece);
		}

		status = label(w * 0.034, h * 0.57, w * 0.5, 26);
		detail = label(w * 0.034, h * 0.61, w * 0.52, 18);
		percentText = label(w * 0.89, h * 0.945, w * 0.1, 18);
		percentText.alignment = RIGHT;

		label(w * 0.64, h * 0.57, w * 0.2, 30).text = 'NATURAL';
		label(w * 0.714, h * 0.57, w * 0.2, 30).text = 'STEREO';
		label(w * 0.59, h * 0.608, w * 0.1, 14).text = 'ENHANCED';
		tag(w * 0.64, h * 0.607, 'DSP');
		tag(w * 0.675, h * 0.607, 'FNF');
	}

	function box(x:Float, y:Float, w:Float, h:Float, color:Int):FlxSprite
	{
		// 1x1 escalado: sin texturas grandes
		var spr = new FlxSprite(x, y).makeGraphic(1, 1, 0xFFFFFFFF);
		spr.scale.set(w, h);
		spr.updateHitbox();
		spr.color = color;
		add(spr);
		return spr;
	}

	function label(x:Float, y:Float, width:Float, size:Int):FlxText
	{
		var text = new FlxText(x, y, width, '', size);
		text.setFormat(Paths.font('vcr.ttf'), size, GREEN);
		add(text);
		return text;
	}

	function tag(x:Float, y:Float, name:String)
	{
		var width:Float = FlxG.width * 0.032;
		box(x, y, width, 22, GREEN).alpha = 0.7;
		var text = label(x, y + 2, width, 16);
		text.alignment = CENTER;
		text.color = 0xFF000000;
		text.text = name;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (!indeterminate) return;
		sweep = (sweep + elapsed * 12) % PIECES;
		for (i in 0...PIECES)
			pieces[i].alpha = ((i - Std.int(sweep) + PIECES) % PIECES) < 3 ? 1 : 0.1;
	}

	public function setIndeterminate(value:Bool):Void
	{
		indeterminate = value;
		if (value) percentText.text = '';
	}

	public function setProgress(percent:Float):Void
	{
		indeterminate = false;
		var lit:Int = Math.floor(Math.max(0, Math.min(1, percent)) * PIECES);
		for (i in 0...PIECES)
			pieces[i].alpha = i < lit ? 1 : 0.1;
		percentText.text = Math.floor(percent * 100) + '%';
	}

	public function setDetails(statusText:String, detailText:String):Void
	{
		if (status.text != statusText) status.text = statusText;
		if (detail.text != detailText) detail.text = detailText;
	}
}
