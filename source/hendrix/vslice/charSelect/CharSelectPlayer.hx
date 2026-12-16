package hendrix.vslice.charSelect;


import hendrix.funkin.FlxAtlasSprite;
class CharSelectPlayer extends FlxAtlasSprite 
{
  /**
   * Posición "de casa" del personaje. En widescreen es el recorte lateral (cutoutSize), así el
   * personaje queda igual respecto al escenario que en 16:9. Antes updatePosition() ponía x = 0
   * cada vez que se cambiaba de personaje y perdía ese desplazamiento.
   */
  public var baseX:Float = 0;
  public var baseY:Float = 0;

  public function new(x:Float, y:Float)
  {
    super(x, y, null);
    baseX = x;
    baseY = y;

    onAnimationComplete.add(function(animLabel:String) { //? changed the hook here
      switch (animLabel)
      {
        case "slidein":
          if (hasAnimation("slidein idle point"))
          {
            playAnimation("slidein idle point", true, false, false);
          }
          else
          {
            playAnimation("idle", true, false, false);
          }
        case "deselect":
          playAnimation("deselect loop start", true, false, true);

        case "slidein idle point", "cannot select Label", "unlock":
          playAnimation("idle", true, false, false);
        case "idle":
          trace('Waiting for onBeatHit');
      }
    });
  }

  public function onBeatHit():Void
  {
    // TODO: There's a minor visual bug where there's a little stutter.
    // This happens because the animation is getting restarted while it's already playing.
    // I tried make this not interrupt an existing idle,
    // but isAnimationFinished() and isLoopComplete() both don't work! What the hell?
    // danceEvery isn't necessary if that gets fixed.
    //
    if (getCurrentAnimation() == "idle")
    {
      //trace('Player beat hit');
      playAnimation("idle", true, false, false);
    }
  };

  public function updatePosition(str:String)
  {
    switch (str)
    {
      case "random":
      default:
        x = baseX;
        y = baseY;
    }
  }

  public function switchChar(str:String)
  {
    switch str
    {
      default:
        loadAtlas("charSelect/" + str + "Chill");
    }

    playAnimation("slidein", true, false, false);

    updateHitbox();

    updatePosition(str);
  }

}
