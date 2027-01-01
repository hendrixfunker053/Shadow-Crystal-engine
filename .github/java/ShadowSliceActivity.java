package Hendrix.shadowslice.fnf;

import android.app.Activity;
import android.app.ActivityManager;
import android.app.ApplicationExitInfo;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.os.Build;
import android.widget.Toast;
import android.content.Intent;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import org.haxe.vslice.extension.Extension;

/** Carga las librerias de Shadow Slice desde assets, sin chocar con las de Shadow Crystal. */
public class ShadowSliceActivity extends MainActivity
{
	private static final String DIR = "shadowslice_libs/arm64-v8a";

	/** Diagnostico: si el arranque anterior murio, copia su registro al portapapeles. */
	private void copyLastCrash()
	{
		if (Build.VERSION.SDK_INT < 30) return;
		try
		{
			ActivityManager am = (ActivityManager) getSystemService(Context.ACTIVITY_SERVICE);
			for (ApplicationExitInfo info : am.getHistoricalProcessExitReasons(getPackageName(), 0, 20))
			{
				if (!info.getProcessName().endsWith(":shadowslice")) continue;

				StringBuilder log = new StringBuilder("SHADOW SLICE salida: motivo=" + info.getReason()
					+ " estado=" + info.getStatus() + " " + info.getDescription() + "\n");
				String pid = String.valueOf(info.getPid());
				java.lang.Process logcat = new ProcessBuilder("logcat", "-d", "-v", "brief", "--pid=" + pid).start();
				try (BufferedReader reader = new BufferedReader(new InputStreamReader(logcat.getInputStream())))
				{
					String line;
					while ((line = reader.readLine()) != null) log.append(line).append('\n');
				}

				// El final es lo que importa
				String text = log.length() > 12000 ? log.substring(0, 300) + "\n...\n" + log.substring(log.length() - 11500) : log.toString();
				ClipboardManager clipboard = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
				clipboard.setPrimaryClip(ClipData.newPlainText("Shadow Slice", text));
				Toast.makeText(this, "Registro del error copiado: pegalo en el chat", Toast.LENGTH_LONG).show();
				return;
			}
		}
		catch (Exception e)
		{
			Log.e("ShadowSlice", "No se pudo leer el registro", e);
		}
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
			intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
			activity.startActivity(intent);
			new Handler(Looper.getMainLooper()).postDelayed(() -> android.os.Process.killProcess(android.os.Process.myPid()), 600);
		});
	}

	@Override
	public void loadLibraries()
	{
		copyLastCrash(); // antes de cargar nada, por si vuelve a caerse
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
