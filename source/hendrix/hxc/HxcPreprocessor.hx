package hendrix.hxc;

/**
 * Convierte un script V-Slice `.hxc` (que declara una `class X extends Base { ... }`) a un script
 * que Iris (hscript-iris 1.1.3, sin soporte de `class`) pueda ejecutar.
 *
 * Reglas:
 *  - `package` / `using` / `@:meta` / `typedef` se eliminan.
 *  - `import funkin.*` se elimina: esas clases las provee HxcShims como variables del script.
 *  - El cuerpo de la clase pasa a ser el script: `var`/`function` de nivel superior.
 *  - Modificadores (`public`, `override`, `static`, `final`, `inline`...) se quitan.
 *  - `function new(` -> `function __new(` y `super(...)` en el constructor -> `__superNew(...)`.
 *  - `super.metodo(` -> `superClass.metodo(`.
 */
typedef HxcParsed =
{
	var code:String;
	var className:String;
	var baseClass:String;
}

class HxcPreprocessor
{
	public static function process(src:String):HxcParsed
	{
		src = src.split('\r').join('');
		src = stripComments(src);

		// package / using / metadata
		src = ~/^\s*package\s+[^;]*;/mg.replace(src, '');
		src = ~/^\s*using\s+[^;]*;/mg.replace(src, '');
		src = ~/@:[A-Za-z_]+(\([^)]*\))?/g.replace(src, '');

		// imports de funkin.* / polymod.* / animate.* los resuelven los shims; el resto lo resuelve Iris
		src = ~/^\s*import\s+(funkin|polymod|animate|openfl\.utils\.Assets)\.[^;]*;/mg.replace(src, '');
		src = ~/^\s*import\s+funkin[^;]*;/mg.replace(src, '');

		src = removeBlocks(src, ~/\btypedef\s+[A-Za-z_0-9]+\s*=\s*\{/);
		src = removeBlocks(src, ~/\benum\s+[A-Za-z_0-9]+\s*\{/);

		var className:String = '';
		var baseClass:String = '';
		var re = ~/\bclass\s+([A-Za-z_0-9]+)(\s+extends\s+([A-Za-z_0-9.]+))?[^{]*\{/;
		if (re.match(src))
		{
			className = re.matched(1);
			baseClass = re.matched(3) != null ? re.matched(3) : '';
			var start:Int = re.matchedPos().pos + re.matchedPos().len;
			var end:Int = matchingBrace(src, start - 1);
			var head:String = src.substr(0, re.matchedPos().pos);
			var body:String = src.substring(start, end);
			var tail:String = src.substr(end + 1);
			src = head + '\n' + body + '\n' + tail;
		}

		// modificadores
		src = ~/\b(public|private|override|static|final|inline|dynamic|extern)\s+(?=(var|function)\b)/g.replace(src, '');
		src = ~/\b(public|private|static|final|inline)\s+(?=(var|function)\b)/g.replace(src, '');
		// `final X = ...` -> `var X = ...`
		src = ~/\bfinal\s+([A-Za-z_])/g.replace(src, 'var $1');

		// propiedades `var X(get, never):T;` no existen en Iris: se quitan (el getter get_X queda como funcion)
		src = ~/\bvar\s+[A-Za-z_0-9]+\s*\(\s*(get|default|null|never|set)[^)]*\)\s*(:\s*[A-Za-z_0-9.<>]+)?\s*(=[^;]*)?;/g.replace(src, '');

		// constructor y super
		src = ~/\bfunction\s+new\s*\(/g.replace(src, 'function __new(');
		src = ~/\bsuper\s*\.\s*([A-Za-z_0-9]+)\s*\(/g.replace(src, 'superClass.$1(');
		src = ~/\bsuper\s*\(/g.replace(src, '__superNew(');

		return {code: src, className: className, baseClass: baseClass};
	}

	static function matchingBrace(s:String, openIdx:Int):Int
	{
		var depth:Int = 0;
		var inStr:String = '';
		var i:Int = openIdx;
		while (i < s.length)
		{
			var c:String = s.charAt(i);
			if (inStr != '')
			{
				if (c == '\\') i++;
				else if (c == inStr) inStr = '';
			}
			else if (c == '"' || c == "'") inStr = c;
			else if (c == '{') depth++;
			else if (c == '}')
			{
				depth--;
				if (depth == 0) return i;
			}
			i++;
		}
		return s.length - 1;
	}

	static function removeBlocks(s:String, re:EReg):String
	{
		while (re.match(s))
		{
			var p = re.matchedPos();
			var end:Int = matchingBrace(s, p.pos + p.len - 1);
			if (end + 1 < s.length && s.charAt(end + 1) == ';') end++;
			s = s.substr(0, p.pos) + s.substr(end + 1);
		}
		return s;
	}

	static function stripComments(s:String):String
	{
		var out:StringBuf = new StringBuf();
		var i:Int = 0;
		var inStr:String = '';
		while (i < s.length)
		{
			var c:String = s.charAt(i);
			var n:String = i + 1 < s.length ? s.charAt(i + 1) : '';
			if (inStr != '')
			{
				out.add(c);
				if (c == '\\' && i + 1 < s.length) { out.add(n); i++; }
				else if (c == inStr) inStr = '';
			}
			else if (c == '"' || c == "'") { inStr = c; out.add(c); }
			else if (c == '/' && n == '/') { while (i < s.length && s.charAt(i) != '\n') i++; continue; }
			else if (c == '/' && n == '*') { i += 2; while (i + 1 < s.length && !(s.charAt(i) == '*' && s.charAt(i + 1) == '/')) i++; i += 2; continue; }
			else out.add(c);
			i++;
		}
		return out.toString();
	}
}
