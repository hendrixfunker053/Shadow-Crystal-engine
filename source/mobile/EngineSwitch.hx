package mobile;

#if android
import lime.system.JNI;
#end

/** Puente con EngineSwitch.java: solo Android y solo si el APK trae V-Slice. **/
class EngineSwitch
{
	public static function isAvailable():Bool
	{
		#if android
		var check:Dynamic = JNI.createStaticMethod('org/psychengine/mobile/EngineSwitch', 'isAvailable', '()Z');
		return check != null && check() == true;
		#else
		return false;
		#end
	}

	public static function openVSlice():Void
	{
		#if android
		var open:Dynamic = JNI.createStaticMethod('org/psychengine/mobile/EngineSwitch', 'openVSlice', '()V');
		if (open != null) open();
		#end
	}
}
