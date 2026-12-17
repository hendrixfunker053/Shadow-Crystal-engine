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
    if(FunkinPath.exists('images/freeplay/icons/${char}pixel.png')){
      if(FunkinPath.exists('images/freeplay/icons/${char}pixel.xml')) type = ANIMATED;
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
        if(char == "parents" || char == "parents-christmas") this.origin.x = 55;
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
        if(char == "parents" || char == "parents-christmas") this.origin.x = 55;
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
      if (FunkinPath.exists('images/freeplay/icons/${name}pixel.png')) lastValid = name;
      if (i < parts.length - 1) name += "-";
    }
    if (lastValid != null) return lastValid;
    if (PIXEL_ALIASES.exists(char))
    {
      var a:String = PIXEL_ALIASES.get(char);
      if (FunkinPath.exists('images/freeplay/icons/${a}pixel.png')) return a;
    }
    return char;
  }
}
enum IconType {
  LEGACY;
  PIXEL;
  ANIMATED;
}
