package shaders;

import openfl.utils.Assets;
import openfl.utils.AssetType;

/**
 * Carga el codigo GLSL de un shader (.frag) desde los assets/mods y, si el archivo NO existe
 * (por ejemplo "There is no TEXT asset with an ID of assets/shared/shaders/hsv.frag"),
 * usa una copia embebida en el codigo. Asi Freeplay y compania nunca crashean por un shader faltante.
 */
class ShaderSource
{
	public static function frag(name:String):String
	{
		var text:String = null;
		try
		{
			var path:String = Paths.getPath('shaders/$name.frag', TEXT, null, false);
			if (path != null && Assets.exists(path, AssetType.TEXT))
				text = Assets.getText(path);
		}
		catch (e:Dynamic)
		{
			text = null;
		}

		if (text == null || StringTools.trim(text).length == 0)
		{
			text = fallback(name);
			trace('Shader "$name.frag" no encontrado: usando la version embebida.');
		}
		return text;
	}

	static function fallback(name:String):String
	{
		return switch (name)
		{
			case 'hsv': HSV;
			case 'grayscale': GRAYSCALE;
			case 'gaussianBlur': BLUR;
			case 'mosaic': MOSAIC;
			default: PASSTHROUGH;
		}
	}

	static inline var PASSTHROUGH:String = "
#pragma header
void main()
{
	gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
}";

	// hue se SUMA (vuelta completa = 1, asi que 1 no cambia nada); sat y val multiplican.
	static inline var HSV:String = "
#pragma header
uniform float _hue;
uniform float _sat;
uniform float _val;

vec3 rgb2hsv(vec3 c)
{
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c)
{
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void main()
{
	vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
	if (color.a <= 0.0 || ((_hue == 0.0 || _hue == 1.0) && _sat == 1.0 && _val == 1.0))
	{
		gl_FragColor = color;
		return;
	}
	vec3 straight = color.rgb / color.a;
	vec3 hsv = rgb2hsv(straight);
	hsv.x = fract(hsv.x + _hue);
	hsv.y = clamp(hsv.y * _sat, 0.0, 1.0);
	hsv.z = clamp(hsv.z * _val, 0.0, 1.0);
	gl_FragColor = vec4(hsv2rgb(hsv) * color.a, color.a);
}";

	static inline var GRAYSCALE:String = "
#pragma header
uniform float _amount;

void main()
{
	vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
	float gray = dot(color.rgb, vec3(0.299, 0.587, 0.114));
	gl_FragColor = vec4(mix(color.rgb, vec3(gray) * color.a, clamp(_amount, 0.0, 1.0)), color.a);
}";

	// Desenfoque de 9 muestras (no es un gaussiano real, igual que en V-Slice).
	static inline var BLUR:String = "
#pragma header
uniform float _amount;

void main()
{
	if (_amount <= 0.0)
	{
		gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
		return;
	}
	vec2 px = vec2(_amount) / openfl_TextureSize;
	vec4 sum = flixel_texture2D(bitmap, openfl_TextureCoordv) * 0.25;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(px.x, 0.0)) * 0.125;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(px.x, 0.0)) * 0.125;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(0.0, px.y)) * 0.125;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(0.0, px.y)) * 0.125;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv + px) * 0.0625;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv - px) * 0.0625;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(px.x, -px.y)) * 0.0625;
	sum += flixel_texture2D(bitmap, openfl_TextureCoordv + vec2(-px.x, px.y)) * 0.0625;
	gl_FragColor = sum;
}";

	static inline var MOSAIC:String = "
#pragma header
uniform vec2 uBlocksize;

void main()
{
	vec2 blocks = openfl_TextureSize / max(uBlocksize, vec2(1.0));
	vec2 uv = floor(openfl_TextureCoordv * blocks + 0.5) / blocks;
	gl_FragColor = flixel_texture2D(bitmap, uv);
}";
}
