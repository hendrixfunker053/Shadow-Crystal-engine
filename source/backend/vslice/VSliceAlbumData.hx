package backend.vslice;

class VSliceAlbumData
{
	public var id:String;
	public var name:String;
	public var artists:Array<String> = [];
	public var albumArtAsset:String = '';
	public var albumTitleAsset:String = '';

	public function new(id:String, raw:Dynamic)
	{
		this.id = id;
		name = VSliceRegistry.getString(raw, 'name', id);
		albumArtAsset = VSliceRegistry.getString(raw, 'albumArtAsset');
		albumTitleAsset = VSliceRegistry.getString(raw, 'albumTitleAsset');
		var list:Dynamic = raw == null ? null : Reflect.field(raw, 'artists');
		if (Std.isOfType(list, Array)) for (artist in (cast list:Array<Dynamic>)) if (artist != null) artists.push(Std.string(artist));
	}
}
