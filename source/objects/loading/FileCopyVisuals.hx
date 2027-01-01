package objects.loading;

import flixel.FlxBasic;
import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * Copia de la pantalla de carga de Shadow Slice (FunkinPreloader, The Funkin' Crew, Apache 2.0),
 * dibujada en pixeles reales de pantalla con la misma geometria, fuentes y filtro VFD.
 * Las fuentes las copia el workflow a assets/fonts/preloader/.
 */
class FileCopyVisuals extends FlxBasic
{
	static inline var GREEN:Int = 0xA4FF11;
	static inline var BAR_PADDING:Float = 20;
	static inline var BAR_HEIGHT:Float = 12;
	static inline var PIECES:Int = 16;

	var root:Sprite = new Sprite();
	var pieces:Array<Sprite> = [];
	var leftText:TextField;
	var percentText:TextField;
	var shader:VFDOverlay;
	var time:Float = 0;
	var title:String = '';
	var counter:String = '';
	var w:Float;
	var h:Float;

	public function new()
	{
		super();
		var stage = Lib.current.stage;
		w = stage.stageWidth;
		h = stage.stageHeight;

		root.graphics.beginFill(0x000000);
		root.graphics.drawRect(0, 0, w, h);
		root.graphics.endFill();

		var lines = new Sprite();
		lines.graphics.lineStyle(2, GREEN);
		lines.graphics.drawRect(-2, 0, w + 4, 30);
		lines.y = h * 0.67;
		root.addChild(lines);

		var pieceWidth:Float = (w - BAR_PADDING * 2) / PIECES;
		for (i in 0...PIECES)
		{
			var piece = new Sprite();
			piece.graphics.beginFill(GREEN);
			piece.graphics.drawRoundRect(0, 0, pieceWidth - 8, BAR_HEIGHT, 4, 4);
			piece.graphics.endFill();
			piece.x = i * pieceWidth;
			piece.y = lines.y + 8;
			piece.alpha = 0.1;
			root.addChild(piece);
			pieces.push(piece);
		}

		// Posiciones medidas sobre la pantalla original a 1080p
		var textY:Float = lines.y - h * 0.1;
		leftText = text(root, h * 0.076, textY, w - BAR_PADDING * 2, 'ds-digital', 32, GREEN, true);
		percentText = text(root, BAR_PADDING, h - BAR_PADDING - BAR_HEIGHT - 20, w - BAR_PADDING * 2, 'ds-digital', 16, GREEN, true,
			TextFormatAlign.RIGHT);

		var group = new Sprite();
		group.graphics.beginFill(GREEN, 1);
		group.graphics.drawRoundRect(0, 40, 64, 20, 5, 5);
		group.graphics.drawRoundRect(70, 40, 58, 20, 5, 5);
		group.graphics.endFill();
		group.graphics.beginFill(GREEN, 0.1);
		group.graphics.drawRoundRect(0, 40, 128, 20, 5, 5);
		group.graphics.endFill();
		group.x = w * 0.64;
		group.y = textY;
		root.addChild(group);

		text(group, 10, 33, 60, 'quantico', 20, 0x000000).text = 'DSP';
		text(group, 78, 33, 60, 'quantico', 20, 0x000000).text = 'FNF';
		text(group, -100, 40, 100, 'inconsolata-black', 16, GREEN).text = 'ENHANCED';
		text(group, 0, 0, 400, 'inconsolata-bold', 36, GREEN).text = 'NATURAL STEREO';

		// Filtro VFD (hexagonos, lineas y ruido) por encima de todo
		var overlay = new Bitmap(new BitmapData(Std.int(w), Std.int(h), true, 0xFFFFFFFF));
		shader = new VFDOverlay();
		overlay.shader = shader;
		root.addChild(overlay);

		stage.addChild(root);
	}

	static function fontName(file:String):String
	{
		var path:String = 'assets/fonts/preloader/$file.ttf';
		if (openfl.utils.Assets.exists(path, openfl.utils.AssetType.FONT)) return openfl.utils.Assets.getFont(path).fontName;
		return openfl.utils.Assets.getFont(Paths.font('vcr.ttf')).fontName;
	}

	function text(parent:Sprite, x:Float, y:Float, width:Float, font:String, size:Int, color:Int, bold:Bool = false,
			?align:TextFormatAlign):TextField
	{
		var field = new TextField();
		field.selectable = false;
		field.x = x;
		field.y = y;
		field.width = width;
		field.height = size * 3;
		var format = new TextFormat(fontName(font), size, color, bold);
		format.align = align == null ? TextFormatAlign.LEFT : align;
		field.defaultTextFormat = format;
		parent.addChild(field);
		return field;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		time += elapsed;
		shader.update(time * 100);

		var dots:String = [for (i in 0...Std.int(time / 0.5) % 3 + 1) '.'].join('');
		var value:String = title + ' \n' + counter + ' ' + dots;
		if (leftText.text != value) leftText.text = value;
	}

	function light(percent:Float):Void
	{
		var count:Int = Std.int(percent * PIECES);
		for (i in 0...PIECES)
			pieces[i].alpha = i <= count ? 0.9 : 0.1;
		percentText.text = Math.floor(percent * 100) + '%';
	}

	public function setIndeterminate(value:Bool):Void
	{
		if (value) light(0);
	}

	public function setProgress(percent:Float):Void
	{
		light(Math.max(0, Math.min(1, percent)));
	}

	public function setDetails(statusText:String, detailText:String):Void
	{
		// "COPYING GAME FILES  45%" -> "Copying game files"
		var clean:String = ~/( +\d+%|\.+)$/.replace(statusText, '').toLowerCase();
		title = clean.charAt(0).toUpperCase() + clean.substr(1);
		var numbers = ~/(\d+) \/ (\d+)/;
		counter = numbers.match(detailText) ? numbers.matched(1) + '/' + numbers.matched(2) : '';
	}

	override public function destroy():Void
	{
		if (root != null && root.parent != null) root.parent.removeChild(root);
		root = null;
		super.destroy();
	}
}
