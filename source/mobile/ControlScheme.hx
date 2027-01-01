package mobile;

import openfl.display.BitmapData;
import openfl.display.Shape;

/**
 * Esquemas de control de Shadow Slice.
 * Geometria tomada de funkin.touch.ui.FunkinHitbox (The Funkin' Crew, Apache 2.0).
 * Carriles: 0 izquierda, 1 abajo, 2 arriba, 3 derecha.
 */
class ControlScheme
{
	public static final LIST:Array<String> = ['Four Lanes', 'Arrows', 'Double Thumb Triangle', 'Double Thumb Square', 'Double Thumb DPad'];

	static inline final DPAD_SIZE:Float = 75;
	static inline final DPAD_RADIUS:Float = 115;
	static final DPAD_ANGLES:Array<Float> = [Math.PI, Math.PI / 2, Math.PI * 1.5, 0];

	public static function isThumb():Bool
		return ClientPrefs.data.hitboxMode.startsWith('Double Thumb');

	/** Carril en el punto dado, o -1. Solo para los esquemas Double Thumb. */
	public static function laneAt(x:Float, y:Float):Int
	{
		var w:Float = FlxG.width;
		var h:Float = FlxG.height;
		var half:Float = w / 2;
		var offset:Float = x >= half ? half : 0;

		switch (ClientPrefs.data.hitboxMode)
		{
			case 'Double Thumb Triangle':
				var dx:Float = (x - offset) / half - 0.5;
				var dy:Float = y / h - 0.5;
				if (Math.abs(dx) > Math.abs(dy)) return dx < 0 ? 0 : 3;
				return dy > 0 ? 1 : 2;

			case 'Double Thumb Square':
				var local:Float = x - offset;
				if (local < w / 8) return 0;
				if (local >= w * 3 / 8) return 3;
				return y >= h / 2 ? 1 : 2;

			default:
				for (side in 0...2)
					for (lane in 0...4)
					{
						var dx:Float = x - dpadX(side, lane);
						var dy:Float = y - dpadY(lane);
						if (dx * dx + dy * dy <= DPAD_SIZE * DPAD_SIZE) return lane;
					}
				return -1;
		}
	}

	static function dpadX(side:Int, lane:Int):Float
	{
		var base:Float = side == 1 ? FlxG.width - DPAD_SIZE * 4 : DPAD_SIZE * 2;
		return base + Math.cos(DPAD_ANGLES[lane]) * DPAD_RADIUS + DPAD_SIZE;
	}

	static function dpadY(lane:Int):Float
		return FlxG.height - DPAD_SIZE * 3.75 + Math.sin(DPAD_ANGLES[lane]) * DPAD_RADIUS + DPAD_SIZE;

	/** Dibujo de las zonas de un carril a media resolucion. */
	public static function laneBitmap(lane:Int):BitmapData
	{
		var w:Float = FlxG.width;
		var h:Float = FlxG.height;
		var shape:Shape = new Shape();
		var g = shape.graphics;
		g.lineStyle(4, 0xFFFFFF, 1);
		g.beginFill(0xFFFFFF, 0.3);

		for (side in 0...2)
		{
			var x:Float = side * w / 2;
			switch (ClientPrefs.data.hitboxMode)
			{
				case 'Double Thumb Triangle':
					var corners:Array<Array<Float>> = [[x, 0], [x + w / 2, 0], [x + w / 2, h], [x, h]];
					var edges:Array<Array<Int>> = [[3, 0], [2, 3], [0, 1], [1, 2]];
					var a = corners[edges[lane][0]];
					var b = corners[edges[lane][1]];
					g.moveTo(a[0], a[1]);
					g.lineTo(b[0], b[1]);
					g.lineTo(x + w / 4, h / 2);
					g.lineTo(a[0], a[1]);

				case 'Double Thumb Square':
					switch (lane)
					{
						case 0: g.drawRect(x, 0, w / 8, h);
						case 1: g.drawRect(x + w / 8, h / 2, w / 4, h / 2);
						case 2: g.drawRect(x + w / 8, 0, w / 4, h / 2);
						default: g.drawRect(x + w * 3 / 8, 0, w / 8, h);
					}

				default:
					g.drawCircle(dpadX(side, lane), dpadY(lane), DPAD_SIZE - 5);
			}
		}
		g.endFill();

		var bitmap:BitmapData = new BitmapData(Math.ceil(w / 2), Math.ceil(h / 2), true, 0);
		var matrix = new openfl.geom.Matrix();
		matrix.scale(0.5, 0.5);
		bitmap.draw(shape, matrix, null, null, null, true);
		return bitmap;
	}
}
