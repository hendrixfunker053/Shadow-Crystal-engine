package hendrix.compatibility.touch;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;

/**
 * Reemplazo de la TouchUtil de P-Slice. Usa FlxG.touches + el mouse (que en movil emula el primer dedo),
 * sin depender del sistema de botones de Psych mobile. Los botones tactiles propios van por mobile.TouchInput.
 */
class TouchUtil
{
	public static var justPressed(get, never):Bool;
	public static var pressed(get, never):Bool;
	public static var justReleased(get, never):Bool;

	static function get_justPressed():Bool
	{
		if (FlxG.mouse.justPressed) return true;
		#if FLX_TOUCH
		for (t in FlxG.touches.list) if (t != null && t.justPressed) return true;
		#end
		return false;
	}

	static function get_pressed():Bool
	{
		if (FlxG.mouse.pressed) return true;
		#if FLX_TOUCH
		for (t in FlxG.touches.list) if (t != null && t.pressed) return true;
		#end
		return false;
	}

	static function get_justReleased():Bool
	{
		if (FlxG.mouse.justReleased) return true;
		#if FLX_TOUCH
		for (t in FlxG.touches.list) if (t != null && t.justReleased) return true;
		#end
		return false;
	}

	/** El puntero (mouse o cualquier dedo) esta sobre el objeto/grupo. */
	public static function overlaps(object:FlxBasic, ?camera:FlxCamera):Bool
	{
		if (object == null || !object.exists || !object.visible) return false;
		var cam:FlxCamera = camera != null ? camera : object.camera;
		if (FlxG.mouse.overlaps(object, cam)) return true;
		#if FLX_TOUCH
		for (t in FlxG.touches.list)
			if (t != null && (t.pressed || t.justPressed || t.justReleased) && t.overlaps(object, cam)) return true;
		#end
		return false;
	}

	/** En P-Slice comprueba hitboxes complejos; aqui basta con el overlap normal (soporta grupos). */
	public static inline function overlapsComplex(object:FlxBasic, ?camera:FlxCamera):Bool
		return overlaps(object, camera);
}
