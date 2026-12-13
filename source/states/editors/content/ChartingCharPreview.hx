package states.editors.content;

import flixel.FlxCamera;
import objects.Character;
import states.editors.ChartingState;
import states.editors.content.MetaNote;

/**
 * Ventana de preview de personaje (como las "Player Preview" / "Opponent Preview" del chart editor de V-Slice):
 * una ventana movible que muestra al personaje haciendo sus animaciones de canto cuando la cancion pasa por sus notas.
 */
@:access(states.editors.ChartingState)
class ChartingCharPreview
{
	static inline var W:Int = 250;
	static inline var H:Int = 270;

	var s:ChartingState;
	var isPlayer:Bool;
	var cam:FlxCamera;
	var char:Character = null;
	var charName:String = '';

	var list:Array<MetaNote> = [];
	var listCount:Int = -1;
	var listAge:Float = 0;
	var ptr:Int = 0;
	var lastPos:Float = 0;
	var holdUntil:Float = 0;
	var lastBeat:Int = -999;

	public var box:PsychUIBox;
	public var shown(default, null):Bool = false;

	public function new(state:ChartingState, player:Bool, x:Float, y:Float)
	{
		s = state;
		isPlayer = player;

		box = new PsychUIBox(x, y, W, H, [player ? 'Player' : 'Opponent']);
		box.scrollFactor.set();
		box.cameras = [s.camUI];
		box.visible = false;
		box.active = false;
		s.add(box);

		cam = new FlxCamera(Std.int(x) + 8, Std.int(y) + 30, W - 16, H - 40);
		cam.bgColor = 0xFF1B1B26;
		cam.visible = false;
		FlxG.cameras.add(cam, false);
	}

	function currentName():String
		return isPlayer ? PlayState.SONG.player1 : PlayState.SONG.player2;

	public function toggle()
	{
		shown = !shown;
		box.visible = box.active = shown;
		cam.visible = shown;
		holdUntil = 0;
		if(shown) rebuildChar();
	}

	public function overlapsMouse():Bool
		return shown && !box.isMinimized && FlxG.mouse.overlaps(box.bg, s.camUI);

	function rebuildChar()
	{
		var name:String = currentName();
		if(char != null && charName == name) return;

		if(char != null)
		{
			s.remove(char, true);
			char.destroy();
			char = null;
		}

		try
		{
			char = new Character(0, 0, name, isPlayer);
			char.cameras = [cam];
			s.add(char);
			charName = name;
			fit();
		}
		catch(e:Dynamic)
		{
			trace('Chart preview: could not create character "$name": $e');
			char = null;
		}
	}

	function fit()
	{
		var z:Float = Math.min((cam.width * 0.9) / Math.max(char.width, 1), (cam.height * 0.9) / Math.max(char.height, 1));
		cam.zoom = FlxMath.bound(z, 0.1, 1.5);
		cam.scroll.set(char.x + char.width / 2 - cam.width / 2, char.y + char.height / 2 - cam.height / 2);
	}

	function rebuildList()
	{
		list = [];
		for (n in s.notes)
		{
			if(n == null) continue;
			var lane:Int = Std.int(n.songData[1]);
			if(isPlayer ? lane < 4 : lane >= 4) list.push(n);
		}
		list.sort(function(a:MetaNote, b:MetaNote) return (a.strumTime < b.strumTime) ? -1 : ((a.strumTime > b.strumTime) ? 1 : 0));
		listCount = s.notes.length;
		listAge = 0;
	}

	function resync(pos:Float)
	{
		rebuildList();
		ptr = 0;
		while(ptr < list.length && list[ptr].strumTime < pos) ptr++;
	}

	public function update(elapsed:Float)
	{
		if(!shown) return;

		// la camara sigue a la ventana cuando se arrastra
		cam.x = box.x + 8;
		cam.y = box.y + 30;
		cam.visible = !box.isMinimized;

		if(char == null || charName != currentName()) rebuildChar();
		if(char == null) return;

		var pos:Float = Conductor.songPosition;
		var playing:Bool = (FlxG.sound.music != null && FlxG.sound.music.playing);

		listAge += elapsed;
		if(s.notes.length != listCount || listAge > 2) resync(pos);
		if(pos < lastPos - 100 || pos > lastPos + 400) resync(pos);
		lastPos = pos;

		if(!playing)
		{
			if(holdUntil > 0)
			{
				holdUntil = 0;
				char.dance();
			}
			return;
		}

		var anims:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];
		while(ptr < list.length && list[ptr].strumTime <= pos)
		{
			var n:MetaNote = list[ptr++];
			if(pos - n.strumTime > 150) continue;

			char.playAnim(anims[Std.int(n.songData[1]) % 4], true);
			char.holdTimer = 0;
			holdUntil = pos + Math.max(n.sustainLength, Conductor.stepCrochet * 4);
		}

		if(holdUntil > 0 && pos >= holdUntil)
		{
			holdUntil = 0;
			char.dance();
		}

		var beat:Int = s.curBeat;
		if(beat != lastBeat)
		{
			lastBeat = beat;
			if(holdUntil <= 0 && beat % Std.int(Math.max(1, char.danceEveryNumBeats)) == 0) char.dance();
		}
	}
}
