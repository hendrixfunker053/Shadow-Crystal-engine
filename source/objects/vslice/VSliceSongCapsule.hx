package objects.vslice;

/** A minimal Psych-native implementation of the V-Slice song capsule animation. */
class VSliceSongCapsule extends FlxSprite
{
	var picoStyle:Bool = false;
	var baseOffsetX:Float = 0;
	public var selected(default, set):Bool = false;

	public function new(?picoStyle:Bool = false)
	{
		super();
		this.picoStyle = picoStyle;
		reloadStyle();
	}

	public function reloadStyle(?picoStyle:Bool):Void
	{
		if (picoStyle != null) this.picoStyle = picoStyle;
		frames = Paths.getSparrowAtlas(this.picoStyle
			? 'freeplay/freeplayCapsule/capsule/freeplayCapsule_pico'
			: 'freeplay/freeplayCapsule/capsule/freeplayCapsule');
		animation.addByPrefix('selected', 'mp3 capsule w backing0', 24, true);
		animation.addByPrefix('unselected', 'mp3 capsule w backing NOT SELECTED', 24, true);
		animation.play(selected ? 'selected' : 'unselected', true);
		// Shadow Slice: la cápsula siempre es opaca (el texto es lo que se atenúa).
		alpha = 1;
		setGraphicSize(Std.int(FlxG.width * 0.35));
		updateHitbox();
		baseOffsetX = offset.x;
		offset.x = baseOffsetX + (selected ? 0 : -5);
	}

	function set_selected(value:Bool):Bool
	{
		if (selected == value) return value;
		selected = value;
		animation.play(value ? 'selected' : 'unselected', true);
		alpha = 1;
		offset.x = baseOffsetX + (value ? 0 : -5);
		return value;
	}
}
