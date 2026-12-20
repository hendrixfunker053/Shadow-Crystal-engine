package hendrix.vslice.freeplay.obj;

import hendrix.compatibility.funkin.FunkinPath;
import hendrix.compatibility.ModsHelper;
import hendrix.compatibility.freeplay.FreeplayHelpers;
import flixel.FlxSprite;
import hendrix.funkin.FlxFilteredSprite;

/**
 * The icon that gets used for Freeplay capsules and char select
 * NOT to be confused with the CharIcon class, which is for the in-game icons
 */
class PixelatedIcon extends FlxFilteredSprite
{
  private inline static final ICON_FRAMERATE = 10;
	public var type:IconType;
  public function new(x:Float, y:Float)
  {
    super(x, y);
    this.makeGraphic(32, 32, 0x00000000);
    this.antialiasing = false;
    this.active = false;
  }

  public function setCharacter(char:String):Void
  {
    //? rewrote this to allow for cuistom character icons
    //60, 10
    //trace(char);
    if(char.startsWith("icon-")) char = char.replace("icon-","");
    char = resolvePixelName(char);
    type = IconType.LEGACY;
    if(hasIcon(char, 'png')){
      if(hasIcon(char, 'xml')) type = ANIMATED;
      else type = PIXEL;
    }
    switch (type){
      case LEGACY:
        // Legacy FNF icon (no freeplay one)
        var charPath:String = "icons/";
        charPath += "icon-";
        charPath += '${char}';
        
        
        var image = Paths.image(charPath);

        if (image == null) //TODO
        {
          trace('[WARN] Character ${char} has no freeplay icon.');
          image = Paths.image("icons/icon-face");
        }
        this.loadGraphic(image,true,Math.floor(image.width / 2), Math.floor(image.height));
        animation.add("idle",[0],ICON_FRAMERATE,false);
        animation.add("confirm",[1],ICON_FRAMERATE,false);
        this.scale.x = this.scale.y = 0.58;
        this.updateHitbox();
        this.origin.x = 100;
        //animation.play("idle");
      case PIXEL:
        // legacy P-Slice freeplay icons
        var image = Paths.image('freeplay/icons/${char}pixel');
        this.loadGraphic(image);
        this.scale.x = this.scale.y = 2;
        this.updateHitbox();
        animation.add("idle",[0],ICON_FRAMERATE,false);
        animation.add("confirm",[0],ICON_FRAMERATE,false);
        this.origin.x = 25;
        // origenes de V-Slice (PixelatedIcon.hx de Shadow Slice): el pivote centra el icono sobre la capsula
        if (char == "sserafim-kazuha") this.origin.x = 195;
        else if (char == "parents-christmas") this.origin.x = 140;

        if (char == "sserafim-kazuha") this.origin.x = 195;
        else if (char == "parents-christmas") this.origin.x = 140;
        else if(char == "parents") this.origin.x = 55;
      case ANIMATED:
        // NEW freeplay animated icon
        frames = FunkinPath.getSparrowAtlas('freeplay/icons/${char}pixel');
        this.active = true;
        this.scale.x = this.scale.y = 2;
        this.updateHitbox();
        this.animation.addByPrefix('idle', 'idle0', ICON_FRAMERATE, true);
        this.animation.addByPrefix('confirm', 'confirm0', ICON_FRAMERATE, false);
        this.animation.addByPrefix('confirm-hold', 'confirm-hold0', ICON_FRAMERATE, true);

        //? If 'idle' has one frame, we don't want to loop over it
        var idleAnim = this.animation.getByName('idle');
        #if !LEGACY_PSYCH
        if(idleAnim?.numFrames == 1) idleAnim.looped = false;
        #end

        this.animation.finishCallback = function(name:String):Void {
          trace('Finish pixel animation: ${name}');
          if (name == 'confirm') this.animation.play('confirm-hold');
        };
        this.origin.x = 25;
        if (char == "sserafim-kazuha") this.origin.x = 195;
        else if (char == "parents-christmas") this.origin.x = 140;
        else if(char == "parents") this.origin.x = 55;
    }
      animation.play("idle");
    
  }

  /**
   * Alias de iconos de Psych -> nombre del icono pixel de V-Slice.
   * Week 5 usa "parents-christmas" / "monster-christmas" y week 6 "senpai-angry", etc.
   */
  static final PIXEL_ALIASES:Map<String, String> = [
    "parents-christmas" => "parents",
    "parent-christmas" => "parents",
    "mom-car" => "mom",
    "monster-christmas" => "monster",
    "senpai-angry" => "senpai",
    "spirit" => "spirit",
    "bf-pixel" => "bf",
    "bf-old" => "bf",
    "dad" => "dad",
    "gf-christmas" => "gf",
    "gf-pixel" => "gf"
  ];

  static var _packaged:Map<String, Bool> = null;

  /**
   * ¿Existe images/freeplay/icons/<name>pixel.<ext>? Se consulta la lista real de assets empaquetados
   * (openfl Assets.list) ademas de Paths.fileExists, porque este ultimo depende del tipo de asset
   * y falla con algunos png/xml empaquetados.
   */
  static function hasIcon(name:String, ext:String):Bool
  {
    if (_packaged == null)
    {
      _packaged = [];
      try
      {
        for (a in openfl.utils.Assets.list())
        {
          var low:String = a.toLowerCase();
          var at:Int = low.indexOf('images/freeplay/icons/');
          if (at < 0) continue;
          _packaged.set(low.substr(at + 'images/freeplay/icons/'.length), true);
        }
      }
      catch (e:Dynamic) { trace('[PixelatedIcon] no se pudo listar assets: ' + e); }
    }
    var file:String = name + 'pixel.' + ext;
    if (_packaged.exists(file.toLowerCase())) return true;
    return FunkinPath.exists('images/freeplay/icons/' + file); // iconos de mods
  }

  /**
   * Igual que PixelatedIcon de V-Slice: prueba los prefijos del id ("parents", "parents-christmas")
   * y se queda con el MAS LARGO que tenga icono pixel. Si ninguno existe, usa los alias de Psych;
   * y si tampoco, devuelve el id tal cual (cae al icono legacy).
   */
  static function resolvePixelName(char:String):String
  {
    var parts:Array<String> = char.split("-");
    var name:String = "";
    var lastValid:String = null;
    for (i in 0...parts.length)
    {
      name += parts[i];
      if (hasIcon(name, 'png')) lastValid = name;
      if (i < parts.length - 1) name += "-";
    }
    if (lastValid != null) return lastValid;
    if (PIXEL_ALIASES.exists(char))
    {
      var a:String = PIXEL_ALIASES.get(char);
      if (hasIcon(a, 'png')) return a;
    }
    // coincidencia por nombre parcial en los iconos empaquetados:
    // "kazuha" -> "sserafim-kazuha", "parents" -> "parents-christmas"
    hasIcon(char, 'png'); // asegura que la tabla _packaged este construida
    var want:String = char.toLowerCase();
    for (key in _packaged.keys())
    {
      if (key.length <= 9 || key.substr(key.length - 9) != 'pixel.png') continue;
      var base:String = key.substr(0, key.length - 9);
      if ((base.length > want.length && base.substr(base.length - want.length - 1) == '-' + want)
        || (base.length > want.length && base.substr(0, want.length + 1) == want + '-'))
        return base;
    }
    return char;
  }
}
enum IconType {
  LEGACY;
  PIXEL;
  ANIMATED;
}
