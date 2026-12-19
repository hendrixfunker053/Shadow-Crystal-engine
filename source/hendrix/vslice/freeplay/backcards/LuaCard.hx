package hendrix.vslice.freeplay.backcards;

#if HSCRIPT_ALLOWED

import hendrix.vslice.components.crash.UserErrorSubstate;
import hendrix.vslice.freeplay.FreeplayState.ExitMoverData;
import hendrix.funkin.players.PlayableCharacter;
import psychlua.HScript;

class LuaCard extends BackingCard
{
    var hscript:HScript;
    var scriptPath:String = "";
    var scriptEnabled:Bool = false;
    var callbacksStarted:Bool = false;

    public static function hasCustomCard(charId:String):Bool
    {
        if (charId == null || charId.trim().length == 0)
            return false;

        try
        {
            return Paths.fileExists('registry/cards/$charId.hx', TEXT);
        }
        catch (e:Dynamic)
        {
            trace('Backing card lookup failed: $e');
            return false;
        }
    }

    public override function new(
        currentCharacter:PlayableCharacter,
        charId:String,
        allowMessages:Bool = true
    )
    {
        super(currentCharacter);

        if (Mods.currentModDirectory == null ||
            Mods.currentModDirectory.trim().length == 0)
            return;

        try
        {
            scriptPath = Paths.getPath(
                'registry/cards/$charId.hx',
                TEXT
            );

            if (scriptPath == null ||
                scriptPath.length == 0 ||
                !NativeFileSystem.exists(scriptPath))
                return;

            hscript = new HScript(null, scriptPath);

            hscript.set('backingCard', this);
            hscript.set('currentCharacter', currentCharacter);

            hscript.set('add', this.add);
            hscript.set('remove', this.remove);
            hscript.set('insert', this.insert);

            hscript.set('backingTextYeah', this.backingTextYeah);
            hscript.set('orangeBackShit', this.orangeBackShit);
            hscript.set('alsoOrangeLOL', this.alsoOrangeLOL);
            hscript.set('pinkBack', this.pinkBack);

            hscript.set('confirmGlow', this.confirmGlow);
            hscript.set('confirmGlow2', this.confirmGlow2);
            hscript.set('confirmTextGlow', this.confirmTextGlow);
            hscript.set('cardGlow', this.cardGlow);

            scriptEnabled = true;

            trace('Loaded custom backing card: $scriptPath');
        }
        catch (e:Dynamic)
        {
            scriptEnabled = false;
            trace('Backing card loading error: $e');

            if (allowMessages)
            {
                FlxTimer.wait(0.5, () ->
                {
                    UserErrorSubstate.makeMessage(
                        "Backing card failed to load",
                        'Path: $scriptPath\n\nError: $e\n\nUsing default card.'
                    );
                });
            }
        }
    }

    function callScript(
        callback:String,
        ?args:Array<Dynamic>
    ):Void
    {
        if (!scriptEnabled || hscript == null)
            return;

        try
        {
            if (hscript.exists(callback))
                hscript.call(
                    callback,
                    args == null ? [] : args
                );
        }
        catch (e:Dynamic)
        {
            scriptEnabled = false;
            trace(
                'Backing card callback "$callback" failed: $e'
            );
        }
    }

    override public function init():Void
    {
        super.init();

        if (callbacksStarted)
            return;

        callbacksStarted = true;

        // Supports both Shadow Slice card formats.
        callScript('onCreate', [playable]);
        callScript('init');
    }

    override public function introDone():Void
    {
        super.introDone();
        callScript('introDone');
    }

    override public function beatHit(curBeat:Int):Void
    {
        super.beatHit(curBeat);
        callScript('beatHit', [curBeat]);
    }

    override public function disappear():Void
    {
        super.disappear();
        callScript('disappear');
    }

    override public function enterCharSel():Void
    {
        super.enterCharSel();
        callScript('enterCharSel');
    }

    override public function confirm():Void
    {
        super.confirm();
        callScript('confirm');
    }

    override public function applyExitMovers(
        ?exitMovers:ExitMoverData,
        ?exitMoversCharSel:ExitMoverData
    ):Void
    {
        super.applyExitMovers(exitMovers, exitMoversCharSel);

        callScript(
            'applyExitMovers',
            [exitMovers, exitMoversCharSel]
        );
    }

    override public function destroy():Void
    {
        if (hscript != null)
        {
            try
            {
                hscript.destroy();
            }
            catch (e:Dynamic)
            {
                trace('Backing card cleanup error: $e');
            }

            hscript = null;
        }

        scriptEnabled = false;
        super.destroy();
    }
}
#end
