package mobile;

import flixel.FlxState;
import flixel.math.FlxMath;
import haxe.io.Bytes;
import haxe.io.Path;
import lime.utils.Assets as LimeAssets;
import states.TitleState;
import objects.loading.LoadingScreenVisuals;
import sys.thread.Mutex;
import sys.thread.Thread;
#if android
import lime.system.JNI;
#end

class CopyState extends FlxState
{
	static inline final MARKER:String = '.psych_assets';
	static final ROOTS:Array<String> = ['assets/', 'mods/'];
	static final ROOT_FILES:Array<String> = ['modsList.txt'];
	static final PRESERVE:Array<String> = ['mods/', 'modsList.txt'];

	var total:Int = 0;
	var copied:Int = 0;
	var failed:Int = 0;
	var currentFile:String = '';
	var stage:String = '';
	var finished:Bool = false;
	var leaving:Bool = false;
	var failures:Array<String> = [];
	var mutex:Mutex = new Mutex();

	#if android
	var nativeRunning:Bool = false;
	var nativeCalls:Map<String, Dynamic> = new Map();

	function nativeCall(name:String, signature:String):Dynamic
	{
		var key:String = name + signature;
		if (!nativeCalls.exists(key))
			nativeCalls.set(key, JNI.createStaticMethod('org/psychengine/mobile/AssetCopier', name, signature));
		return nativeCalls.get(key);
	}
	#end

	var loadingVisuals:LoadingScreenVisuals;
	var elapsedTime:Float = 0;
	var verifying:Bool = false;
	var lastProgressAt:Float = 0;
	var lastDone:Int = -1;
	var shownProgress:Float = 0;

	public static function needsCopy():Bool
	{
		try
		{
			if (!FileSystem.exists(MARKER) || File.getContent(MARKER) != StorageUtil.getInstallStamp()) return true;
			return missingFiles(1).length > 0;
		}
		catch (e:Dynamic)
		{
			return true;
		}
	}

	static function shouldExtract(id:String):Bool
	{
		if (id.startsWith('manifest/') || id.startsWith('__')) return false;
		if (LimeAssets.exists(id, lime.utils.AssetType.FONT)) return false;
		return !unextractable().contains(id);
	}

	static function hasData(id:String):Bool
	{
		try
		{
			return LimeAssets.getBytes(id) != null || LimeAssets.getText(id) != null;
		}
		catch (e:Dynamic)
		{
			return false;
		}
	}

	static inline final SKIP_FILE:String = '.psych_unextractable';
	static var skipList:Array<String> = null;

	static function unextractable():Array<String>
	{
		if (skipList != null) return skipList;
		skipList = [];
		try
		{
			if (FileSystem.exists(SKIP_FILE))
				skipList = [for (line in File.getContent(SKIP_FILE).split('\n')) if (line.length > 0) line];
		}
		catch (e:Dynamic) {}
		return skipList;
	}

	public static function missingFiles(limit:Int = -1):Array<String>
	{
		var missing:Array<String> = [];
		for (id in LimeAssets.list())
		{
			if (!shouldExtract(id)) continue;
			if (!FileSystem.exists(id))
			{
				missing.push(id);
				if (limit > 0 && missing.length >= limit) break;
			}
		}
		return missing;
	}

	override function create()
	{
		super.create();

		StorageUtil.ensureFolders();

		// Reuse the exact visual component used between songs. Only the labels
		// and progress value differ while Android extracts the packaged assets.
		loadingVisuals = new LoadingScreenVisuals(true);
		add(loadingVisuals);
		loadingVisuals.setDetails('PREPARING GAME FILES...', 'Checking installed assets');

		#if android
		stage = 'Copying from the APK';
		try
		{
			JNI.createStaticMethod('org/psychengine/mobile/AssetCopier', 'start', '(Ljava/lang/String;)V')(StorageUtil.getGameDir());
			nativeRunning = true;
		}
		catch (e:Dynamic)
		{
			// Si el copiador nativo no arranca, se salta directo a la verificacion en vez de quedarse parado.
			trace('AssetCopier no disponible: $e');
			failures.push('AssetCopier: $e');
			Thread.create(function() {
				verifyFromManifest();
				mutex.acquire();
				finished = true;
				mutex.release();
			});
		}
		#else
		Thread.create(function() {
			copyFromBundle();
			verifyFromManifest();
			mutex.acquire();
			finished = true;
			mutex.release();
		});
		#end
	}

	static function shouldPreserve(path:String):Bool
	{
		for (prefix in PRESERVE)
			if (path.startsWith(prefix)) return true;
		return false;
	}

	static function isGameFile(path:String):Bool
	{
		if (ROOT_FILES.contains(path)) return true;
		for (root in ROOTS)
			if (path.startsWith(root)) return true;
		return false;
	}

	function setProgress(file:String, ok:Bool)
	{
		mutex.acquire();
		copied++;
		currentFile = file;
		if (!ok)
		{
			failed++;
			failures.push(file);
		}
		mutex.release();
	}

	#if ios
	function bundleRoot():String
	{
		var app:String = Path.addTrailingSlash(lime.system.System.applicationDirectory);
		if (FileSystem.exists(app + 'assets/assets') || FileSystem.exists(app + 'assets/mods') || FileSystem.exists(app + 'assets/modsList.txt'))
			return app + 'assets/';
		return app;
	}

	function collect(root:String, relative:String, out:Array<String>)
	{
		var full:String = root + relative;
		if (!FileSystem.exists(full)) return;
		if (FileSystem.isDirectory(full))
		{
			for (entry in FileSystem.readDirectory(full))
				collect(root, relative.length > 0 ? relative + '/' + entry : entry, out);
		}
		else out.push(relative);
	}
	#end

	function copyFromBundle()
	{
		#if ios
		var root:String = bundleRoot();
		var files:Array<String> = [];
		for (dir in ['assets', 'mods']) collect(root, dir, files);
		for (file in ROOT_FILES) if (FileSystem.exists(root + file)) files.push(file);

		mutex.acquire();
		stage = 'Copying from the app';
		total = files.length;
		mutex.release();

		for (file in files)
		{
			var ok:Bool = true;
			try
			{
				if (!(shouldPreserve(file) && FileSystem.exists(file)))
					copyWithRetry(function() return File.getBytes(root + file), file);
			}
			catch (e:Dynamic)
			{
				ok = false;
			}
			setProgress(file, ok);
		}
		#end
	}

	function verifyFromManifest()
	{
		// Fase nueva: el contador se reinicia (antes se sumaba al de la copia y el progreso saltaba hacia atras)
		mutex.acquire();
		stage = 'Checking files';
		verifying = true;
		total = 0;
		copied = 0;
		mutex.release();

		var missing:Array<String> = missingFiles();

		mutex.acquire();
		total = missing.length;
		copied = 0;
		mutex.release();

		for (id in missing)
		{
			var ok:Bool = true;
			try
			{
				copyWithRetry(function() {
					var bytes:Bytes = LimeAssets.getBytes(id);
					if (bytes == null)
					{
						var text:String = LimeAssets.getText(id);
						if (text != null) bytes = Bytes.ofString(text);
					}
					return bytes;
				}, id);
			}
			catch (e:Dynamic)
			{
				ok = false;
			}
			if (!ok && !hasData(id))
			{
				ok = true;
				unextractable().push(id);
			}
			setProgress(id, ok);
		}

		try
		{
			if (unextractable().length > 0) File.saveContent(SKIP_FILE, unextractable().join('\n'));
		}
		catch (e:Dynamic) {}
	}

	static function copyWithRetry(read:Void->Bytes, target:String)
	{
		var error:Dynamic = null;
		for (attempt in 0...3)
		{
			try
			{
				var bytes:Bytes = read();
				if (bytes == null) throw 'Missing asset: $target';
				var dir:String = Path.directory(target);
				if (dir.length > 0 && !FileSystem.exists(dir)) FileSystem.createDirectory(dir);
				var temp:String = target + '.part';
				File.saveBytes(temp, bytes);
				if (FileSystem.stat(temp).size != bytes.length) throw 'Size mismatch: $target';
				if (FileSystem.exists(target)) FileSystem.deleteFile(target);
				FileSystem.rename(temp, target);
				return;
			}
			catch (e:Dynamic)
			{
				error = e;
			}
		}
		throw error;
	}

	/** Acorta rutas largas con "..." en medio para que no se salgan de la pantalla. */
	static function shortenPath(path:String, max:Int = 56):String
	{
		if (path == null || path.length <= max) return path;
		var keep:Int = Std.int((max - 3) / 2);
		return path.substr(0, keep) + '...' + path.substr(path.length - keep);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		#if android
		if (nativeRunning)
		{
			try
			{
				// Los metodos JNI se cachean: crearlos cada frame (4 veces) hacia caer los FPS de la pantalla de carga.
				var nativeTotal:Int = nativeCall('getTotal', '()I')();
				var nativeDone:Int = nativeCall('getDone', '()I')();
				var nativeFailed:Int = nativeCall('getFailed', '()I')();
				var current:String = nativeCall('getCurrent', '()Ljava/lang/String;')();
				mutex.acquire();
				total = nativeTotal;
				copied = nativeDone;
				failed = nativeFailed;
				currentFile = current == null ? '' : current;
				mutex.release();

				if (nativeCall('isFinished', '()Z')() == true)
				{
					nativeRunning = false;
					var list:String = nativeCall('getFailures', '()Ljava/lang/String;')();
					if (list != null)
						for (line in list.split('\n'))
							if (line.length > 0) failures.push(line);
					Thread.create(function() {
						verifyFromManifest();
						mutex.acquire();
						finished = true;
						mutex.release();
					});
				}
			}
			catch (e:Dynamic)
			{
				// Si el puente JNI falla a mitad, se sigue con la verificacion en vez de quedarse colgado
				trace('AssetCopier JNI error: $e');
				nativeRunning = false;
				failures.push('AssetCopier: $e');
				Thread.create(function() {
					verifyFromManifest();
					mutex.acquire();
					finished = true;
					mutex.release();
				});
			}
		}
		#end

		mutex.acquire();
		var done:Int = copied;
		var all:Int = total;
		var errors:Int = failed;
		var complete:Bool = finished;
		var file:String = currentFile;
		var isVerifying:Bool = verifying;
		mutex.release();

		elapsedTime += elapsed;
		if (done != lastDone)
		{
			lastDone = done;
			lastProgressAt = elapsedTime;
		}

		var secs:String = Std.string(Math.floor(elapsedTime));
		var errorText:String = errors > 0 ? '  -  $errors failed' : '';

		if (all <= 0)
		{
			// Todavia no se sabe cuantos archivos hay (Android escanea el APK): modo indeterminado, sin "0 / 0"
			loadingVisuals.setIndeterminate(true);
			loadingVisuals.setDetails(isVerifying ? 'CHECKING FILES...' : 'PREPARING GAME FILES...',
				(isVerifying ? 'Looking for missing files' : 'Scanning the installed package') + ' (' + secs + 's)');
		}
		else
		{
			var target:Float = Math.min(1, done / all);
			// El stand avanza suave en vez de dar saltos
			shownProgress = FlxMath.lerp(shownProgress, target, Math.min(1, elapsed * 10));
			if (Math.abs(shownProgress - target) < 0.002) shownProgress = target;
			loadingVisuals.setProgress(shownProgress);

			var percent:Int = Std.int(Math.floor(target * 100));
			var title:String = isVerifying ? 'CHECKING FILES' : 'COPYING GAME FILES';
			var line:String = '$done / $all' + errorText + '  (' + secs + 's)';
			var stalled:Bool = !complete && (elapsedTime - lastProgressAt) > 8;
			loadingVisuals.setDetails('$title  $percent%',
				(stalled ? 'Still working... ' : '') + line + (file.length > 0 ? '\n' + shortenPath(file) : ''));
		}

		if (complete && !leaving)
		{
			leaving = true;
			try
			{
				if (failures.length > 0)
				{
					StorageUtil.ensureFolders();
					File.saveContent('crash/copy_failures.txt', failures.join('\n'));
				}
				File.saveContent(MARKER, StorageUtil.getInstallStamp());
			}
			catch (e:Dynamic) {}

			#if LUA_ALLOWED
			Mods.pushGlobalMods();
			#end
			Mods.loadTopMod();
			FlxG.switchState(new TitleState());
		}
	}
}
