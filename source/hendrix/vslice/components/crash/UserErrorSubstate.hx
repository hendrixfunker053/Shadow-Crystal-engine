package hendrix.vslice.components.crash;

import flixel.FlxCamera;
import flixel.text.FlxText;
import flixel.util.FlxColor;

/**
 * Version simplificada del UserErrorSubstate de P-Slice: muestra un mensaje de error de usuario
 * (cancion/sticker/script que falta) sobre el estado actual. Se cierra con ACCEPT, BACK o un toque.
 */
class UserErrorSubstate extends MusicBeatSubstate
{
	var title:String;
	var description:String;
	var camOverlay:FlxCamera;

	public static function makeMessage(errorMessage:String, description:String):Void
	{
		var state:flixel.FlxState = FlxG.state;
		while (state.subState != null)
			state = state.subState;
		state.persistentUpdate = false;
		state.openSubState(new UserErrorSubstate(errorMessage, description));
	}

	public function new(title:String, description:String)
	{
		this.title = title;
		this.description = description;
		super();
	}

	override function create():Void
	{
		camOverlay = new FlxCamera();
		camOverlay.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camOverlay, false);
		cameras = [camOverlay];

		var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xDD000000);
		bg.scrollFactor.set();
		add(bg);

		var font:String = Paths.font('vcr.ttf');
		var head = new FlxText(40, 60, FlxG.width - 80, title, 40);
		head.setFormat(font, 40, 0xFFFF5555, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(head);

		var body = new FlxText(40, 140, FlxG.width - 80, description, 22);
		body.setFormat(font, 22, FlxColor.WHITE, LEFT);
		add(body);

		var hint = new FlxText(40, FlxG.height - 70, FlxG.width - 80, 'Press ACCEPT / BACK or tap to continue', 22);
		hint.setFormat(font, 22, 0xFFB8B8B8, LEFT);
		add(hint);

		super.create();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (controls.ACCEPT || controls.BACK || FlxG.mouse.justPressed || (FlxG.touches.list.length > 0 && FlxG.touches.justStarted().length > 0))
			close();
	}

	override function destroy():Void
	{
		if (camOverlay != null) FlxG.cameras.remove(camOverlay);
		super.destroy();
	}
}
