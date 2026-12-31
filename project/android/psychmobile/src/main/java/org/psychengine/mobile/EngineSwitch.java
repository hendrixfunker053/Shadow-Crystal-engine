package org.psychengine.mobile;

import android.app.Activity;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Handler;
import android.os.Looper;
import android.os.Process;
import android.util.Log;
import android.widget.Toast;
import org.haxe.extension.Extension;

/**
 * Cambia al motor V-Slice, que vive en el mismo APK como otra Activity
 * (en su propio proceso, con sus propias librerias nativas).
 */
public class EngineSwitch
{
	private static final String VSLICE_ACTIVITY = "Hendrix.shadowslice.fnf.ShadowSliceActivity";

	public static boolean isAvailable()
	{
		Activity activity = Extension.mainActivity;
		if (activity == null) return false;

		try
		{
			activity.getPackageManager().getActivityInfo(new ComponentName(activity.getPackageName(), VSLICE_ACTIVITY), 0);
			return true;
		}
		catch (PackageManager.NameNotFoundException e)
		{
			return false;
		}
	}

	public static void openVSlice()
	{
		final Activity activity = Extension.mainActivity;
		if (activity == null) return;

		activity.runOnUiThread(new Runnable()
		{
			@Override
			public void run()
			{
				try
				{
					Intent intent = new Intent();
					intent.setComponent(new ComponentName(activity.getPackageName(), VSLICE_ACTIVITY));
					intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
					activity.startActivity(intent);

					// Libera la RAM de este motor una vez lanzado el otro.
					new Handler(Looper.getMainLooper()).postDelayed(new Runnable()
					{
						@Override
						public void run()
						{
							Process.killProcess(Process.myPid());
						}
					}, 600);
				}
				catch (Exception e)
				{
					Log.e("EngineSwitch", "No se pudo abrir V-Slice", e);
					Toast.makeText(activity, "No se pudo abrir V-Slice", Toast.LENGTH_LONG).show();
				}
			}
		});
	}
}
