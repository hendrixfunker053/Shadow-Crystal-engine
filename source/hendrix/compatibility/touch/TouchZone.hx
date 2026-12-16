package hendrix.compatibility.touch;

import flixel.FlxSprite;
import flixel.util.FlxColor;

/** Zona tactil invisible (reemplaza TouchZone de Psych mobile). Expone pressed / justPressed / justReleased. */
class TouchZone extends FlxSprite
{
	public var pressed(default, null):Bool = false;
	public var justPressed(default, null):Bool = false;
	public var justReleased(default, null):Bool = false;

	public function new(x:Float, y:Float, width:Int, height:Int, color:FlxColor = FlxColor.TRANSPARENT)
	{
		super(x, y);
		makeGraphic(width, height, FlxColor.WHITE);
		this.color = color;
		alpha = 0; // invisible, pero sigue participando en el overlap
		scrollFactor.set();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		var over:Bool = TouchUtil.overlaps(this);
		justPressed = over && TouchUtil.justPressed;
		pressed = over && TouchUtil.pressed;
		justReleased = over && TouchUtil.justReleased;
	}
}
