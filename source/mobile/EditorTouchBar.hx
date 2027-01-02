package mobile;

#if mobile
import flixel.FlxG;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.ui.Keyboard as K;

/** Barra táctil de los editores: cada botón envía la misma tecla que un teclado real. */
class EditorTouchBar extends Sprite
{
	static var current:EditorTouchBar;

	var keys:Sprite = new Sprite();
	var down:Map<Int, Bool> = new Map();

	public static function init():Void
	{
		FlxG.signals.preStateSwitch.add(hide);
		FlxG.signals.postStateSwitch.add(refresh);
	}

	static function hide():Void
	{
		if (current == null) return;
		current.releaseAll();
		FlxG.stage.removeChild(current);
		current = null;
	}

	static function refresh():Void
	{
		var list:Array<Array<Dynamic>> = switch (Type.getClassName(Type.getClass(FlxG.state)).split('.').pop())
		{
			case 'ChartingState': [['Play', K.SPACE], ['◀ Sec', K.A], ['Sec ▶', K.D], ['▲', K.UP], ['▼', K.DOWN], ['Nota -', K.Q], ['Nota +', K.E], ['Zoom -', K.Z], ['Zoom +', K.X], ['Borrar', K.DELETE], ['CTRL', K.CONTROL], ['SHIFT', K.SHIFT], ['Z', K.Z], ['Y', K.Y], ['C', K.C], ['V', K.V], ['S', K.S], ['Probar', K.ENTER], ['Salir', K.ESCAPE]];
			case 'CameraEditorState': [['Play', K.SPACE], ['◀', K.LEFT], ['▶', K.RIGHT], ['▲', K.UP], ['▼', K.DOWN], ['Inicio', K.HOME], ['Fin', K.END], ['Borrar', K.DELETE], ['CTRL', K.CONTROL], ['SHIFT', K.SHIFT], ['Z', K.Z], ['Y', K.Y], ['S', K.S], ['Salir', K.ESCAPE]];
			case 'CharacterEditorState': [['◀', K.LEFT], ['▶', K.RIGHT], ['▲', K.UP], ['▼', K.DOWN], ['Anim ▲', K.W], ['Anim ▼', K.S], ['Cam ◀', K.J], ['Cam ▶', K.L], ['Cam ▲', K.I], ['Cam ▼', K.K], ['Zoom -', K.Q], ['Zoom +', K.E], ['Play', K.SPACE], ['Reset', K.R], ['SHIFT', K.SHIFT], ['Salir', K.ESCAPE]];
			case 'StageEditorState': [['◀', K.LEFT], ['▶', K.RIGHT], ['▲', K.UP], ['▼', K.DOWN], ['Cam ◀', K.J], ['Cam ▶', K.L], ['Cam ▲', K.I], ['Cam ▼', K.K], ['Zoom -', K.Q], ['Zoom +', K.E], ['Reset', K.R], ['SHIFT', K.SHIFT], ['Salir', K.ESCAPE]];
			default: null;
		}
		if (list == null) return;
		current = new EditorTouchBar(list);
		FlxG.stage.addChild(current);
	}

	function new(list:Array<Array<Dynamic>>)
	{
		super();
		var size:Float = FlxG.stage.stageHeight / 9;

		// Evita que el toque atraviese la barra y haga clic en el editor
		var blocked:Array<String> = [MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_UP];
		blocked.push(TouchEvent.TOUCH_BEGIN);
		blocked.push(TouchEvent.TOUCH_END);
		for (type in blocked)
			addEventListener(type, function(e:Event) e.stopPropagation());

		addChild(keys);
		for (i in 0...list.length)
		{
			// Columnas de 7, pegadas al borde izquierdo
			var b = button(list[i][0], size);
			b.x = Std.int(i / 7) * size * 1.05;
			b.y = size * 1.4 + (i % 7) * size * 1.05;
			keys.addChild(b);

			var code:Int = list[i][1];
			if (code == K.CONTROL || code == K.SHIFT)
			{
				// Modificadores: un toque los fija, otro los suelta
				b.addEventListener(MouseEvent.MOUSE_DOWN, function(_)
				{
					var on = !down.exists(code);
					send(code, on);
					b.alpha = on ? 1 : 0.6;
				});
			}
			else
			{
				b.addEventListener(MouseEvent.MOUSE_DOWN, function(_) send(code, true));
				for (type in [MouseEvent.MOUSE_UP, MouseEvent.MOUSE_OUT])
					b.addEventListener(type, function(_) if (down.exists(code)) send(code, false));
			}
		}

		var toggle = button('☰', size);
		toggle.y = size * 0.2;
		toggle.addEventListener(MouseEvent.MOUSE_DOWN, function(_) keys.visible = !keys.visible);
		addChild(toggle);
	}

	function button(label:String, size:Float):Sprite
	{
		var b = new Sprite();
		b.graphics.beginFill(0x000000);
		b.graphics.drawRoundRect(0, 0, size, size, size * 0.25);
		b.graphics.endFill();
		b.alpha = 0.6;

		var t = new TextField();
		t.defaultTextFormat = new TextFormat('_sans', Std.int(size * 0.24), 0xFFFFFF, true, null, null, null, null, 'center');
		t.text = label;
		t.width = size;
		t.height = size * 0.4;
		t.y = size * 0.32;
		t.selectable = false;
		t.mouseEnabled = false;
		b.addChild(t);
		return b;
	}

	function send(code:Int, press:Bool):Void
	{
		if (press) down.set(code, true) else down.remove(code);
		FlxG.stage.dispatchEvent(new KeyboardEvent(press ? KeyboardEvent.KEY_DOWN : KeyboardEvent.KEY_UP, true, false, 0, code,
			null, down.exists(K.CONTROL), false, down.exists(K.SHIFT)));
	}

	function releaseAll():Void
		for (code in [for (k in down.keys()) k])
			send(code, false);
}
#end
