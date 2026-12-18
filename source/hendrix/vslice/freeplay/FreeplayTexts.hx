package hendrix.vslice.freeplay;

import hendrix.funkin.players.PlayableCharacter;

/**
 * Texto de las 3 lineas que se desplazan detras del DJ (BOYFRIEND / HOT BLOODED... / PROTECT YO NUTS).
 *
 * Prioridad:
 *  1. Registry del personaje:  freeplayDJ.songTexts = { "<songId>": { "text1": "...", "text2": "...", "text3": "..." } }
 *     (cualquier campo que falte cae al siguiente nivel)
 *  2. Tabla del code (DEFAULTS), para canciones especiales del juego base.
 *  3. Texto base del personaje (text1/text2/text3 del registry, o el de BF por defecto).
 */
class FreeplayTexts
{
  /** songId (minusculas) -> [text1, text2, text3]. Una cadena vacia = usar el siguiente nivel. */
  public static final DEFAULTS:Map<String, Array<String>> = [
    "spaghetti" => ["SPECIAL", "SPECIAL", "SPECIAL"]
  ];

  public static function resolve(character:Null<PlayableCharacter>, index:Int, songId:Null<String>):String
  {
    if (songId != null && character != null)
    {
      var id:String = songId.toLowerCase();

      // 1) registry del personaje (mods)
      var dj:Dynamic = character.getFreeplayDJData();
      var all:Dynamic = (dj != null) ? Reflect.field(dj, 'songTexts') : null;
      var entry:Dynamic = (all != null) ? Reflect.field(all, songId) ?? Reflect.field(all, id) : null;
      if (entry != null)
      {
        var v:Dynamic = Reflect.field(entry, 'text' + index);
        if (Std.isOfType(v, String) && (v : String).length > 0) return v;
      }

      // 2) tabla del code
      var d:Array<String> = DEFAULTS.get(id);
      if (d != null && index >= 1 && index <= d.length && d[index - 1].length > 0) return d[index - 1];
    }
    // 3) texto base
    return character != null ? character.getFreeplayDJText(index) : '';
  }
}
