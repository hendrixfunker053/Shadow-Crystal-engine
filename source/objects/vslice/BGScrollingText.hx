package objects.vslice;

import flixel.math.FlxPoint;
import flixel.util.FlxSort;

/**
 * Repeating marquee used by the official V-Slice/P-Slice Freeplay backing cards.
 * Rewritten against FlxText so it can run on Psych Engine without Funkin wrappers.
 */
class BGScrollingText extends FlxText
{
	var positions:Array<FlxPoint> = [];
	var cachedPosition:FlxPoint = FlxPoint.get();

	public var scrollSpeed:Float = 1;
	public var spacing:Float = 20;
	public var visibleWidth:Float = FlxG.width;

	public function new(x:Float, y:Float, text:String, width:Float = 1280, ?bold:Bool = false, ?size:Int = 48)
	{
		super(x, y, 0, text, size);
		visibleWidth = width;
		this.bold = bold == true;
		font = Paths.font('vcr.ttf');
		@:privateAccess
		regenGraphic();

		var itemWidth:Float = Math.max(80, frameWidth);
		var count:Int = Std.int(Math.ceil(visibleWidth / itemWidth)) + 2;
		for (i in 0...count) positions.push(FlxPoint.get(i * (itemWidth + spacing), 0));
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var itemWidth:Float = Math.max(80, frameWidth);
		for (p in positions)
		{
			p.x -= scrollSpeed * (elapsed / (1 / 60));
			if (scrollSpeed > 0 && p.x < -itemWidth)
			{
				positions.sort(function(a, b) return FlxSort.byValues(FlxSort.ASCENDING, a.x, b.x));
				p.x = positions[positions.length - 1].x + itemWidth + spacing;
			}
			else if (scrollSpeed < 0 && p.x > visibleWidth + itemWidth)
			{
				positions.sort(function(a, b) return FlxSort.byValues(FlxSort.ASCENDING, a.x, b.x));
				p.x = positions[0].x - itemWidth - spacing;
			}
		}
	}

	override public function draw():Void
	{
		cachedPosition.set(x, y);
		for (p in positions)
		{
			setPosition(cachedPosition.x + p.x, cachedPosition.y + p.y);
			super.draw();
		}
		setPosition(cachedPosition.x, cachedPosition.y);
	}

	override public function destroy():Void
	{
		for (p in positions) if (p != null) p.put();
		positions = [];
		cachedPosition.put();
		super.destroy();
	}
}
