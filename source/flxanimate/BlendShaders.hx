package flxanimate;

import flixel.system.FlxAssets.FlxShader;

/**
 * OpenFL no dibuja HARDLIGHT ni OVERLAY en GPU (los pinta como NORMAL), y los atlas de V-Slice los usan
 * para el sombreado de los personajes. Se aproximan en dos pasadas con mezclas que la GPU si soporta:
 *
 *   HARDLIGHT(src, dst) = src <= 0.5 ? dst * 2src        : screen(dst, 2src - 1)
 *                           ^ pasada MULTIPLY (este shader)  ^ pasada SCREEN (el otro shader)
 *
 * Cada shader deja pasar solo su mitad (el resto queda neutro: x1 en multiply, +0 en screen).
 * Los colores llegan premultiplicados, por eso se divide por alpha y se vuelve a multiplicar.
 */
class BlendShaders
{
	static var _mul:FlxShader;
	static var _scr:FlxShader;

	/** Pasada para los tonos oscuros (usar con BlendMode.MULTIPLY). */
	public static var hardLightMultiply(get, never):FlxShader;

	/** Pasada para los tonos claros (usar con BlendMode.SCREEN). */
	public static var hardLightScreen(get, never):FlxShader;

	static function get_hardLightMultiply():FlxShader
	{
		if (_mul == null) _mul = new HardLightMultiplyShader();
		return _mul;
	}

	static function get_hardLightScreen():FlxShader
	{
		if (_scr == null) _scr = new HardLightScreenShader();
		return _scr;
	}
}

class HardLightMultiplyShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		void main()
		{
			vec4 col = flixel_texture2D(bitmap, openfl_TextureCoordv);
			float a = col.a;
			vec3 c = (a > 0.0) ? col.rgb / a : vec3(0.0);
			vec3 f = mix(vec3(1.0), min(c * 2.0, vec3(1.0)), step(c, vec3(0.5)));
			gl_FragColor = vec4(f * a, a);
		}
	')
	public function new()
	{
		super();
	}
}

class HardLightScreenShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		void main()
		{
			vec4 col = flixel_texture2D(bitmap, openfl_TextureCoordv);
			float a = col.a;
			vec3 c = (a > 0.0) ? col.rgb / a : vec3(0.0);
			vec3 g = max(c * 2.0 - 1.0, vec3(0.0));
			gl_FragColor = vec4(g * a, a);
		}
	')
	public function new()
	{
		super();
	}
}
