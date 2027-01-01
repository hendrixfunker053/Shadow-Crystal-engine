package Hendrix.shadowslice.fnf;

import android.app.Activity;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.util.Log;
import java.io.File;
import java.io.IOException;

/** Lo que abre el icono de la app: arranca el ultimo motor que estuvo activo. */
public class LaunchActivity extends Activity
{
	private static final String SLICE = "Hendrix.shadowslice.fnf.ShadowSliceActivity";

	/** Un archivo y no SharedPreferences: cada motor corre en su propio proceso. */
	public static void remember(Context context, boolean slice)
	{
		File marker = new File(context.getNoBackupFilesDir(), "last_engine_slice");
		if (!slice) marker.delete();
		else
		{
			try { marker.createNewFile(); }
			catch (IOException e) { Log.e("ShadowSlice", "No se pudo guardar el motor", e); }
		}
	}

	@Override
	protected void onCreate(Bundle state)
	{
		super.onCreate(state);
		boolean slice = new File(getNoBackupFilesDir(), "last_engine_slice").exists();
		// Si Shadow Slice fallara al arrancar, la siguiente vez se abre Shadow Crystal
		remember(this, false);

		String target = slice ? SLICE : findShadowCrystal();
		if (target != null)
		{
			Intent intent = new Intent();
			intent.setComponent(new ComponentName(getPackageName(), target));
			intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
			startActivity(intent);
		}
		finish();
	}

	private String findShadowCrystal()
	{
		try
		{
			for (ActivityInfo info : getPackageManager().getPackageInfo(getPackageName(), PackageManager.GET_ACTIVITIES).activities)
			{
				if (info.name.endsWith(".MainActivity") && !info.name.startsWith("Hendrix.shadowslice.")) return info.name;
			}
		}
		catch (PackageManager.NameNotFoundException e)
		{
			Log.e("ShadowSlice", "Sin info del paquete", e);
		}
		return null;
	}
}
