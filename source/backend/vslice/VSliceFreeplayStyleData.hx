package backend.vslice;

class VSliceFreeplayStyleData
{
	public var id:String;
	public var bgAsset:String = '';
	public var selectorAsset:String = '';
	public var numbersAsset:String = 'digital_numbers';
	public var capsuleAsset:String = '';
	public var capsuleTextColors:Array<String> = [];
	public var startDelay:Float = 1;

	public function new(id:String, raw:Dynamic)
	{
		this.id = id;
		bgAsset = VSliceRegistry.getString(raw, 'bgAsset');
		selectorAsset = VSliceRegistry.getString(raw, 'selectorAsset');
		numbersAsset = VSliceRegistry.getString(raw, 'numbersAsset', 'digital_numbers');
		capsuleAsset = VSliceRegistry.getString(raw, 'capsuleAsset');
		startDelay = VSliceRegistry.getFloat(raw, 'startDelay', 1);
		var colors:Dynamic = raw == null ? null : Reflect.field(raw, 'capsuleTextColors');
		if (Std.isOfType(colors, Array))
			for (color in (cast colors:Array<Dynamic>)) if (color != null) capsuleTextColors.push(Std.string(color));
	}
}
