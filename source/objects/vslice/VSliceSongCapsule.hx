package objects.vslice;

/** Psych-native capsule with a registry-selected V-Slice/V-Slice atlas. */
class VSliceSongCapsule extends FlxSprite
{
	var styleAsset:String = '';
	var baseOffsetX:Float = 0;
	var hasAtlas:Bool = false;
	public var selected(default, set):Bool = false;

	public function new(?styleAsset:String = null)
	{
		super();
		reloadStyle(styleAsset);
	}

	public function reloadStyle(?asset:String):Void
	{
		if (asset != null && asset.length > 0) styleAsset = asset;
		if (styleAsset == null || styleAsset.length == 0)
			styleAsset = 'freeplay/freeplayCapsule/capsule/freeplayCapsule';

		var loaded:Bool = false;
		var candidates:Array<String> = [styleAsset];
		if (styleAsset.indexOf('_pico') >= 0)
			candidates.push('freeplay/freeplayCapsule/capsule/freeplayCapsule_pico');
		else
			candidates.push('freeplay/freeplayCapsule/capsule/freeplayCapsule');

		for (candidate in candidates)
		{
			try
			{
				var atlas = Paths.getSparrowAtlas(candidate);
				if (atlas == null) continue;
				frames = atlas;
				animation.addByPrefix('selected', 'mp3 capsule w backing0', 24, true);
				animation.addByPrefix('unselected', 'mp3 capsule w backing NOT SELECTED', 24, true);
				loaded = true;
				break;
			}
			catch (e:Dynamic)
			{
				trace('Freeplay capsule atlas unavailable ($candidate): ' + Std.string(e));
			}
		}

		hasAtlas = loaded;
		if (!loaded)
		{
			// Keep the list navigable if an optional submodule atlas is missing.
			makeGraphic(Std.int(FlxG.width * 0.35), 82, 0xFF25283A);
			color = 0xFF25283A;
		}
		else
			animation.play(selected ? 'selected' : 'unselected', true);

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
		if (hasAtlas && animation != null)
			animation.play(value ? 'selected' : 'unselected', true);
		else
			color = value ? 0xFF343A55 : 0xFF25283A;
		alpha = 1;
		offset.x = baseOffsetX + (value ? 0 : -5);
		return value;
	}
}
