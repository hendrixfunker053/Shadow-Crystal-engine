package funkin.ui.mainmenu;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.ui.transition.Transition;

/** Selector de editores, pensado para tocar con el dedo. */
class ShadowEditorsMenu extends funkin.ui.MusicBeatSubState
{
  var buttons:Array<FlxText> = [];
  var actions:Array<Void->Void> = [];
  var leaving:Bool = false;
  // Evita que el toque que abrio el menu elija una opcion
  var ready:Bool = false;

  override function create():Void
  {
    super.create();

    var bg:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
    bg.scale.set(FlxG.width, FlxG.height);
    bg.updateHitbox();
    bg.scrollFactor.set();
    bg.alpha = 0.85;
    add(bg);

    #if FEATURE_CHART_EDITOR
    addOption('CHART EDITOR', () -> Transition.switchState(() -> new funkin.ui.debug.charting.ChartEditorState(), {
      // ChartEditorState.queryAssets necesita parámetros del editor; este menú
      // no dispone de ellos, así que evita una consulta incompatible.
      assetQuery: Transition.NO_ASSETS,
      transition: None
    }));
    #end
    #if FEATURE_CAMERA_EDITOR
    addOption('CAMERA EDITOR', () -> Transition.switchState(() -> new funkin.ui.debug.cameraeditor.CameraEditorState(), {
      // CameraEditorState no expone queryAssets en esta versión de V-Slice.
      assetQuery: Transition.NO_ASSETS,
      transition: None
    }));
    #end
    #if FEATURE_ASSET_EDITOR
    addOption('ASSET EDITOR', () -> FlxG.switchState(() -> new funkin.ui.debug.asseteditor.AssetEditorState()));
    #end
    addOption('BACK', close);
  }

  function addOption(label:String, action:Void->Void):Void
  {
    var text:FlxText = new FlxText(0, 130 + buttons.length * 130, FlxG.width, label, 56);
    text.alignment = CENTER;
    text.scrollFactor.set();
    add(text);
    buttons.push(text);
    actions.push(action);
  }

  override function update(elapsed:Float):Void
  {
    super.update(elapsed);
    if (leaving) return;

    if (!ready)
    {
      ready = !FlxG.mouse.pressed && FlxG.touches.list.length == 0;
      return;
    }

    #if android
    if (FlxG.android.justReleased.BACK)
    {
      close();
      return;
    }
    #end

    for (i in 0...buttons.length)
    {
      var tapped:Bool = FlxG.mouse.justReleased && FlxG.mouse.overlaps(buttons[i], camera);
      for (touch in FlxG.touches.list)
        if (touch.justReleased && touch.overlaps(buttons[i], camera)) tapped = true;

      if (tapped)
      {
        leaving = i < actions.length - 1; // la ultima es BACK
        actions[i]();
        return;
      }
    }
  }
}
