package Hendrix.shadowslice.fnf;

import android.app.Activity;
import android.content.Intent;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import org.haxe.vslice.extension.Extension;

/** Carga las librerias de Shadow Slice desde assets, sin chocar con las de Shadow Crystal. */
public class ShadowSliceActivity extends MainActivity
{
	private static final String DIR = "shadowslice_libs/arm64-v8a";

	/** Se llama desde Haxe: mods-slice, junto a la carpeta mods de Shadow Crystal. */
	public static String getModsDir()
	{
		Activity activity = Extension.mainActivity;
		if (activity == null) return "";

		File dir = new File(org.psychengine.mobile.Storage.getGameDir(activity), "mods-slice");
		if (!dir.isDirectory() && !dir.mkdirs()) return "";
		return dir.getAbsolutePath();
	}

	/** Se llama desde Haxe: abre mods-slice del Storage Type activo. */
	public static void openModsDir()
	{
		getModsDir(); // la crea si falta
		org.psychengine.mobile.DataFolder.open(Extension.mainActivity, "mods-slice");
	}

	/** Se llama desde Haxe: abre Shadow Crystal y cierra este proceso. */
	public static void backToShadowCrystal()
	{
		final Activity activity = Extension.mainActivity;
		if (activity == null) return;

		activity.runOnUiThread(() ->
		{
			Intent intent = activity.getPackageManager().getLaunchIntentForPackage(activity.getPackageName());
			if (intent == null) return;
			LaunchActivity.remember(activity, false);
			intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
			activity.startActivity(intent);
			new Handler(Looper.getMainLooper()).postDelayed(() -> android.os.Process.killProcess(android.os.Process.myPid()), 600);
		});
	}

	private final Handler rememberHandler = new Handler(Looper.getMainLooper());
	private final Runnable rememberSlice = () -> LaunchActivity.remember(this, true);

	@Override
	protected void onResume()
	{
		super.onResume();
		// Solo se recuerda tras unos segundos funcionando, para no quedar atrapado si falla
		rememberHandler.postDelayed(rememberSlice, 8000);
	}

	@Override
	protected void onPause()
	{
		rememberHandler.removeCallbacks(rememberSlice);
		super.onPause();
	}

	@Override
	public void loadLibraries()
	{
		try
		{
			long stamp = getPackageManager().getPackageInfo(getPackageName(), 0).lastUpdateTime;
			File out = new File(getNoBackupFilesDir(), "shadowslice_libs_" + stamp);
			out.mkdirs();

			// Borra las librerias que dejaron instalaciones anteriores
			File[] previous = getNoBackupFilesDir().listFiles();
			if (previous != null)
			{
				for (File dir : previous)
				{
					if (!dir.getName().startsWith("shadowslice_libs_") || dir.equals(out)) continue;
					File[] old = dir.listFiles();
					if (old != null) for (File file : old) file.delete();
					dir.delete();
				}
			}

			// Primero las dependencias: si no, Android toma el libc++_shared de Shadow Crystal
			java.util.List<String> order = new java.util.ArrayList<>(java.util.Arrays.asList(getLibraries()));
			for (String dependency : new String[] {"vlc", "c++_shared"})
			{
				if (order.remove(dependency)) order.add(0, dependency);
			}

			for (String name : order)
			{
				String file = "lib" + name + ".so";
				File target = new File(out, file);
				if (!target.exists() && !extract(file, target))
				{
					System.loadLibrary(name); // no venia aparte: se usa la del APK
					continue;
				}
				System.load(target.getAbsolutePath());
			}
		}
		catch (Exception e)
		{
			Log.e("ShadowSlice", "No se pudieron cargar las librerias", e);
			throw new UnsatisfiedLinkError(e.toString());
		}
	}

	private boolean extract(String file, File target) throws IOException
	{
		String[] all = getAssets().list(DIR);
		if (all == null || !java.util.Arrays.asList(all).contains(file)) return false;

		File temp = new File(target.getPath() + ".tmp");
		try (InputStream in = getAssets().open(DIR + "/" + file); OutputStream os = new FileOutputStream(temp))
		{
			byte[] buffer = new byte[65536];
			int n;
			while ((n = in.read(buffer)) > 0) os.write(buffer, 0, n);
		}
		target.getParentFile().mkdirs();
		if (!temp.renameTo(target)) throw new IOException("No se pudo guardar " + file);
		target.setReadOnly();
		return true;
	}

	@Override
	protected String getMainSharedObject()
	{
		long stamp = 0;
		try { stamp = getPackageManager().getPackageInfo(getPackageName(), 0).lastUpdateTime; }
		catch (Exception e) { Log.e("ShadowSlice", "Sin info del paquete", e); }
		return new File(getNoBackupFilesDir(), "shadowslice_libs_" + stamp + "/libApplicationMain.so").getAbsolutePath();
	}
}
