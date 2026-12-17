package hendrix.hxc;

#if (HSCRIPT_ALLOWED && MODS_ALLOWED)
import crowplexus.iris.Iris;
import crowplexus.iris.IrisConfig;
import hendrix.hxc.HxcPreprocessor;
import hendrix.hxc.HxcShims.HxcBase;
import sys.io.File;

/**
 * Un archivo .hxc cargado. Es independiente de psychlua.HScript: usa su propia instancia de Iris
 * para no mezclarse con los scripts .hx de Psych.
 */
class HxcScript
{
	public var path:String;
	public var mod:String;
	/** Carpeta de scripts/: modules, songs, stages, characters, weeks, levels, notekinds, events... */
	public var category:String;
	public var className:String = '';
	public var base:HxcBase;
	public var iris:Iris;
	public var failed:Bool = false;

	/** Prioridad efectiva: `this.priority = X` en el script gana sobre el valor de super(). */
	public var priority(get, never):Int;
	function get_priority():Int
	{
		if (iris != null && iris.exists('priority'))
		{
			var p:Dynamic = iris.get('priority');
			if (Std.isOfType(p, Int)) return p;
		}
		return base != null ? base.priority : 1000;
	}

	public function new(path:String, mod:String, category:String)
	{
		this.path = path;
		this.mod = mod;
		this.category = category;
	}

	public function load():Bool
	{
		try
		{
			var parsed:HxcParsed = HxcPreprocessor.process(File.getContent(path));
			className = parsed.className;
			base = new HxcBase(categoryKind(category));

			iris = new Iris(parsed.code, new IrisConfig(path, false, true));
			iris.set('superClass', base);
			iris.set('__superNew', function(?a:Dynamic, ?b:Dynamic, ?c:Dynamic) base.init(a, b, c));
			iris.set('this', iris);
			HxcBridge.install(iris);
			iris.set('Std', Std);
			iris.set('Math', Math);
			HxcHandler.exposeGlobals(iris);
			iris.execute();

			// constructor del script (`function new()`)
			if (iris.exists('__new')) iris.call('__new', []);
			return true;
		}
		catch (e:Dynamic)
		{
			failed = true;
			trace('[HXC] Error cargando $path: $e');
			return false;
		}
	}

	public function call(fn:String, ?args:Array<Dynamic>):Dynamic
	{
		if (failed || iris == null) return null;
		if (!iris.exists(fn)) return null;
		try
		{
			var r = iris.call(fn, args == null ? [] : args);
			return r != null ? r.returnValue : null;
		}
		catch (e:Dynamic)
		{
			trace('[HXC] Error en $className.$fn ($path): $e');
			return null;
		}
	}

	public function destroy():Void
	{
		call('onDestroy', [{}]);
		if (iris != null) iris.destroy();
		iris = null;
	}

	static function categoryKind(c:String):String
	{
		return switch (c)
		{
			case 'modules': 'module';
			case 'songs': 'song';
			case 'stages': 'stage';
			case 'characters': 'character';
			case 'weeks', 'levels': 'level';
			case 'notekinds': 'notekind';
			case 'events': 'event';
			case 'notestyles': 'notestyle';
			case 'options': 'options';
			case 'dialogue': 'dialogue';
			case 'sprite': 'sprite';
			default: c;
		}
	}
}
#end
