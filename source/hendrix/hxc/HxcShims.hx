package hendrix.hxc;

/**
 * Clases base minimas de V-Slice (funkin.modding.module.Module, funkin.ui.story.Level, ...)
 * expuestas a los scripts .hxc como objetos dinamicos (`superClass`).
 * Cada kind define los eventos que el handler despacha y los valores por defecto de super.
 */
class HxcBase
{
	public var id:String = '';
	public var priority:Int = 1000;
	public var active:Bool = true;
	/** Filtro de estado de `Module(id, prio, {state: X})`; null = siempre activo. */
	public var stateFilter:Dynamic = null;
	public var kind:String = '';
	public var extra:Dynamic = {};

	public function new(kind:String) { this.kind = kind; }

	/** `super(id, priority, params)` desde el constructor del script. */
	public function init(?a:Dynamic, ?b:Dynamic, ?c:Dynamic):Void
	{
		if (Std.isOfType(a, String)) id = a;
		if (Std.isOfType(b, Int)) priority = b;
		var params:Dynamic = (c != null) ? c : (b != null && !Std.isOfType(b, Int) ? b : null);
		if (params != null && Reflect.hasField(params, 'state')) stateFilter = Reflect.field(params, 'state');
		if (Std.isOfType(a, String) && kind != 'module') extra = {assetPath: a};
	}

	// Eventos de Module / Character / Song / Stage: por defecto no hacen nada.
	public function onCreate(e:Dynamic):Void {}
	public function onDestroy(e:Dynamic):Void {}
	public function onUpdate(e:Dynamic):Void {}
	public function onStateChangeBegin(e:Dynamic):Void {}
	public function onStateChangeEnd(e:Dynamic):Void {}
	public function onSubStateOpenBegin(e:Dynamic):Void {}
	public function onSubStateOpenEnd(e:Dynamic):Void {}
	public function onSubStateCloseEnd(e:Dynamic):Void {}
	public function onSongStart(e:Dynamic):Void {}
	public function onSongEnd(e:Dynamic):Void {}
	public function onSongLoad(e:Dynamic):Void {}
	public function onBeatHit(e:Dynamic):Void {}
	public function onStepHit(e:Dynamic):Void {}
	public function onNoteHit(e:Dynamic):Void {}
	public function onNoteMiss(e:Dynamic):Void {}
	public function onCountdownStart(e:Dynamic):Void {}
	public function onGameOver(e:Dynamic):Void {}
	public function onDialogueStart(e:Dynamic):Void {}
	public function getSongDisplayNames(difficultyId:String):Array<String> return [];
}
