package hendrix.compatibility.touch;

/** Gestos de deslizar, apoyados en mobile.TouchInput (misma deteccion que usa el Freeplay de Shadow Crystal). */
class SwipeUtil
{
	public static var swipeLeft(get, never):Bool;
	public static var swipeRight(get, never):Bool;
	public static var swipeUp(get, never):Bool;
	public static var swipeDown(get, never):Bool;

	static function get_swipeLeft():Bool
	{
		#if mobile return mobile.TouchInput.justSwiped('ui_left'); #else return false; #end
	}

	static function get_swipeRight():Bool
	{
		#if mobile return mobile.TouchInput.justSwiped('ui_right'); #else return false; #end
	}

	static function get_swipeUp():Bool
	{
		#if mobile return mobile.TouchInput.justSwiped('ui_up'); #else return false; #end
	}

	static function get_swipeDown():Bool
	{
		#if mobile return mobile.TouchInput.justSwiped('ui_down'); #else return false; #end
	}
}
