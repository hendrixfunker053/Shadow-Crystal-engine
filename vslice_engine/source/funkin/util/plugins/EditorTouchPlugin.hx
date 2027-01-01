package funkin.util.plugins;

import flixel.FlxBasic;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;

/**
 * Tactil para los editores:
 * un dedo = clic / arrastrar, mantener = clic derecho, dos dedos arrastrando = rueda.
 */
@:access(openfl.display.Stage)
class EditorTouchPlugin extends FlxBasic
{
  static inline final HOLD_TIME:Float = 0.5;
  static inline final MOVE_LIMIT:Float = 24;
  static inline final WHEEL_STEP:Float = 40;

  var primary:Null<Int> = null;
  var secondary:Null<Int> = null;
  var x:Float = 0;
  var y:Float = 0;
  var startX:Float = 0;
  var startY:Float = 0;
  var scroll:Float = 0;
  var held:Float = 0;
  var gesture:Bool = false;
  var releasePending:Bool = false;

  public static function initialize():Void
  {
    #if mobile
    var plugin:EditorTouchPlugin = new EditorTouchPlugin();
    FlxG.plugins.addPlugin(plugin);
    FlxG.stage.addEventListener(TouchEvent.TOUCH_BEGIN, plugin.onBegin);
    FlxG.stage.addEventListener(TouchEvent.TOUCH_MOVE, plugin.onMove);
    FlxG.stage.addEventListener(TouchEvent.TOUCH_END, plugin.onEnd);
    #end
  }

  static function inEditor():Bool
  {
    if (FlxG.state == null) return false;
    var name:String = Type.getClassName(Type.getClass(FlxG.state));
    return name.indexOf('funkin.ui.debug.') == 0 && name.indexOf('EditorState') != -1;
  }

  function send(type:String, delta:Int = 0):Void
  {
    FlxG.stage.__mouseX = x;
    FlxG.stage.__mouseY = y;
    // MouseEvent.delta es de solo lectura: debe establecerse desde el constructor.
    var event:MouseEvent = new MouseEvent(type, true, false, x, y, null, false, false, false, false, delta);
    FlxG.stage.dispatchEvent(event);
  }

  function onBegin(e:TouchEvent):Void
  {
    if (!inEditor()) return;
    if (primary == null)
    {
      primary = e.touchPointID;
      x = startX = e.stageX;
      y = startY = e.stageY;
      held = 0;
      gesture = false;
    }
    else if (secondary == null)
    {
      secondary = e.touchPointID;
      gesture = true;
      scroll = 0;
      releasePending = true;
    }
  }

  function onMove(e:TouchEvent):Void
  {
    if (e.touchPointID != primary) return;
    if (secondary != null)
    {
      scroll += e.stageY - y;
      while (Math.abs(scroll) >= WHEEL_STEP)
      {
        var step:Int = scroll > 0 ? 1 : -1;
        scroll -= step * WHEEL_STEP;
        send(MouseEvent.MOUSE_WHEEL, step);
      }
    }
    x = e.stageX;
    y = e.stageY;
    if (!gesture) send(MouseEvent.MOUSE_MOVE);
  }

  function onEnd(e:TouchEvent):Void
  {
    if (e.touchPointID == secondary) secondary = null;
    else if (e.touchPointID == primary)
    {
      primary = null;
      secondary = null;
      releasePending = true;
    }
  }

  override public function update(elapsed:Float):Void
  {
    // Si el sistema ya emula el raton no se duplica el evento
    if (releasePending)
    {
      releasePending = false;
      if (FlxG.mouse.pressed && inEditor()) send(MouseEvent.MOUSE_UP);
      return;
    }
    if (primary == null || gesture || !inEditor()) return;

    var still:Bool = Math.abs(x - startX) < MOVE_LIMIT && Math.abs(y - startY) < MOVE_LIMIT;
    if (held == 0 && !FlxG.mouse.pressed) send(MouseEvent.MOUSE_DOWN);

    held += elapsed;
    if (still && held >= HOLD_TIME)
    {
      gesture = true;
      send(MouseEvent.MOUSE_UP);
      send(MouseEvent.RIGHT_MOUSE_DOWN);
      send(MouseEvent.RIGHT_MOUSE_UP);
    }
  }
}
