package hendrix.vslice.charSelect;

import flixel.util.FlxColor;
import flxanimate.effects.FlxTint;
import hendrix.funkin.FlxAtlasSprite;
import hendrix.compatibility.funkin.FunkinPath as Paths; 
class Lock extends FlxAtlasSprite
{
  var colors:Array<FlxColor> = [
    0x31F2A5, 0x20ECCD, 0x24D9E8,
    0x20ECCD, 0x20C8D4, 0x209BDD,
    0x209BDD, 0x2362C9, 0x243FB9
  ]; // lock colors, in a nx3 matrix format

  public function new(x:Float = 0, y:Float = 0, index:Int)
  {
    super(x, y, "charSelect/lock");

    var tint:FlxTint = new FlxTint(colors[index], 1);

    var arr:Array<String> = ["lock", "lock top 1", "lock top 2", "lock top 3", "lock base fuck it"];

    var func = function(name) {
      var symbol = anim.symbolDictionary[name];
      if (symbol != null && symbol.timeline.get("color") != null) symbol.timeline.get("color").get(0).colorEffect = tint;
    }
    for (symbol in arr)
    {
      func(symbol);
    }

    playAnimation("idle");

    // Igual que funkin.ui.charSelect.Lock de V-Slice/Shadow Slice: el atlas del candado se dibuja
    // desde su centro, así que sin este offset los candados salen corridos de su celda
    // (derecha y abajo) y no coinciden con la cuadrícula de iconos.
    offset.set(OFFSET_X, OFFSET_Y);
  }

  /** Ajuste fino por si tu versión del atlas necesita moverlos un poco. */
  public static inline var OFFSET_X:Float = 230;
  public static inline var OFFSET_Y:Float = 110;

  /**
   * Ajuste extra (en px de juego) solo para la fila de abajo (candados 7, 8 y 9).
   * Negativo = más arriba. Se aplica en CharSelectSubState.updateIconPositions().
   */
  public static inline var BOTTOM_ROW_OFFSET_Y:Float = -45;

  /** Fila de arriba (candados 1, 2 y 3). Negativo = más arriba. */
  public static inline var TOP_ROW_OFFSET_Y:Float = -22;

  /** Candado a la derecha de BF (celda 6, fila del medio, columna derecha). */
  public static inline var MID_RIGHT_OFFSET_Y:Float = -22;
}
