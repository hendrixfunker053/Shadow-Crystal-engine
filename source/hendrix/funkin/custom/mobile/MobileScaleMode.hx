package hendrix.funkin.custom.mobile;

import flixel.math.FlxPoint;

/**
 * Reemplazo de MobileScaleMode de P-Slice: Shadow Crystal ya maneja pantallas anchas con
 * mobile.WideScreen / WideScaleMode, asi que aqui solo se exponen los mismos valores
 * (wideScale, recortes, notch) calculados a partir de FlxG.width.
 */
class MobileScaleMode
{
	static var _wide:FlxPoint = FlxPoint.get(1, 1);
	static var _cutout:FlxPoint = FlxPoint.get(0, 0);
	static var _notch:FlxPoint = FlxPoint.get(0, 0);

	/** Escala del juego respecto al tamano inicial (>1 en pantallas anchas). */
	public static var wideScale(get, never):FlxPoint;
	/** Ancho total de las barras laterales en coordenadas de juego. */
	public static var gameCutoutSize(get, never):FlxPoint;
	public static var cutoutSize(get, never):FlxPoint;
	/** El notch ya lo absorbe WideScaleMode, por eso es 0. */
	public static var gameNotchSize(get, never):FlxPoint;

	static function get_wideScale():FlxPoint
		return _wide.set(FlxG.width / FlxG.initialWidth, FlxG.height / FlxG.initialHeight);

	static function get_gameCutoutSize():FlxPoint
		return _cutout.set(Math.max(0, FlxG.width - FlxG.initialWidth), 0);

	static function get_cutoutSize():FlxPoint
		return get_gameCutoutSize();

	static function get_gameNotchSize():FlxPoint
		return _notch.set(0, 0);
}
