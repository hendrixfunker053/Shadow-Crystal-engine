package objects.vslice;

/** A minimal Psych-native implementation of the V-Slice song capsule animation. */
class VSliceSongCapsule extends FlxSprite
{
	var picoStyle:Bool = false;
	public var selected(default, set):Bool = false;

	public function new(?picoStyle:Bool = false)
	{
		super();
		this.picoStyle = picoStyle;
		alpha = 0.72;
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
		alpha = selected ? 1 : 0.72;
		setGraphicSize(Std.int(FlxG.width * 0.35));
		updateHitbox();
	}

	function set_selected(value:Bool):Bool
	{
		if (selected == value) return value;
		selected = value;
		animation.play(value ? 'selected' : 'unselected', true);
		alpha = value ? 1 : 0.72;
		return value;
	}
}
