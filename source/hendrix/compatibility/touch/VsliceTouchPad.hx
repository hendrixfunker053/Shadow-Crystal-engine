package hendrix.compatibility.touch;

import flixel.FlxCamera;
import flixel.group.FlxSpriteGroup;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import hendrix.funkin.IntervalShake;
import mobile.MobileButton;
import mobile.TouchButton;

/** Un "boton" logico del pad: solo expone justPressed / pressed como el touchPad de P-Slice. */
class PadButton
{
	public var justPressed(get, never):Bool;
	public var pressed(get, never):Bool;

	var _justPressed:Void->Bool;
	var _pressed:Void->Bool;

	public function new(?justPressed:Void->Bool, ?pressed:Void->Bool)
	{
		_justPressed = justPressed;
		_pressed = pressed;
	}

	function get_justPressed():Bool
		return _justPressed != null && _justPressed();

	function get_pressed():Bool
		return _pressed != null && _pressed();
}

/**
 * Botones tactiles de Shadow Crystal para el Freeplay de V-Slice (reemplaza al touchPad de P-Slice):
 * Back (MobileButton.back), RESET, MODIFIERS, FAVORITE y CHARACTER. Misma API que usaba P-Slice:
 * buttonA/B/C/X/Y/F/Up/Down con justPressed/pressed. A/Up/Down no tienen boton: la seleccion se hace
 * arrastrando y tocando las capsulas.
 */
class VsliceTouchPad extends FlxSpriteGroup
{
	public var backButton:MobileButton;
	public var resetButton:TouchButton;
	public var modifiersButton:TouchButton;
	public var favoriteButton:TouchButton;
	public var charButton:TouchButton;

	public var buttonA:PadButton = new PadButton();
	public var buttonUp:PadButton = new PadButton();
	public var buttonDown:PadButton = new PadButton();
	public var buttonB:PadButton;
	public var buttonC:PadButton;
	public var buttonY:PadButton;
	public var buttonF:PadButton;
	public var buttonX:PadButton;

	/** Cuanto se desplaza el pad al salir de pantalla (slide). */
	static inline final HIDE_OFFSET:Float = 700;

	var padCamera:FlxCamera;
	var slideTween:FlxTween;

	public function new(?camera:FlxCamera, showCharacter:Bool = true)
	{
		super(0, 0);
		padCamera = camera;
		scrollFactor.set();

		backButton = MobileButton.back(camera);
		backButton.anchorRight = false; // el grupo se mueve (slide), asi que la X no se recalcula sola
		backButton.x = FlxG.width - backButton.width - 16;
		add(backButton);

		var y:Float = FlxG.height - 62;
		resetButton = makeButton('freeplay_touch_reset', 'RESET', 'reset', backButton.x - 170, y);
		modifiersButton = makeButton('freeplay_touch_changers', 'MODIFIERS', 'modifiers', resetButton.x - 170, y);
		favoriteButton = makeButton('freeplay_touch_favorite', 'FAVORITE', null, modifiersButton.x - 170, y);
		charButton = makeButton('freeplay_touch_character', 'CHARACTER', null, favoriteButton.x - 170, y);
		charButton.visible = showCharacter;

		buttonB = new PadButton(function() return mobile.TouchInput.buttonTapped(backButton));
		buttonC = new PadButton(function() return modifiersButton.justTapped);
		buttonY = new PadButton(function() return resetButton.justTapped);
		buttonF = new PadButton(function() return favoriteButton.justTapped);
		buttonX = new PadButton(function() return charButton.visible && charButton.justTapped);
	}

	function makeButton(phraseKey:String, label:String, image:Null<String>, x:Float, y:Float):TouchButton
	{
		var button:TouchButton = new TouchButton(x, y, Language.getPhrase(phraseKey, label));
		if (image != null) button.useImage(Paths.image('mobile/freeplay/$image'));
		if (padCamera != null) button.cameras = [padCamera];
		add(button);
		return button;
	}

	/** Habilita o deshabilita todos los botones (por ejemplo mientras hay un substate encima). */
	public function setEnabled(value:Bool):Void
	{
		visible = active = value;
	}

	/** Entra deslizandose desde el borde derecho. */
	public function slideIn(duration:Float = 0.6):Void
	{
		cancelTween();
		x = HIDE_OFFSET;
		slideTween = FlxTween.tween(this, {x: 0}, duration, {ease: FlxEase.backInOut});
	}

	/** Sale deslizandose hacia el borde derecho. */
	public function slideOut(duration:Float = 1.2):Void
	{
		cancelTween();
		slideTween = FlxTween.tween(this, {x: HIDE_OFFSET}, duration, {ease: FlxEase.backOut});
	}

	/** Aparece tras quedar fuera de pantalla (alpha de TouchButton lo gestiona el propio boton, asi que se usa el slide). */
	public function fadeIn(duration:Float = 0.8):Void
	{
		cancelTween();
		x = HIDE_OFFSET;
		slideTween = FlxTween.tween(this, {x: 0}, duration, {ease: FlxEase.circOut});
	}

	public function fadeOut(duration:Float = 0.6):Void
	{
		cancelTween();
		slideTween = FlxTween.tween(this, {x: HIDE_OFFSET}, duration, {ease: FlxEase.backIn});
	}

	public function shake():Void
	{
		IntervalShake.shake(this, 0.6, 1 / 24, 0.24, 0, FlxEase.quadOut);
	}

	function cancelTween():Void
	{
		if (slideTween != null)
		{
			slideTween.cancel();
			slideTween = null;
		}
	}

	override function destroy()
	{
		cancelTween();
		super.destroy();
	}
}
