package substates.vslice;
import flxanimate.FlxAnimate;
import flxanimate.data.AnimationData.Loop;

import states.FreeplayState;
import backend.vslice.VSlicePlayerRegistry;
import backend.vslice.VSlicePlayerData;
import openfl.utils.AssetType;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.FlxSprite;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import openfl.display.BlendMode;

/**
 * Psych API port of the V-Slice Character Select presentation.
 * Keeps the signature V-Slice stage, crowd, speakers, lights, nametags and
 * character atlases, while using Psych Controls and TouchInput for navigation.
 * Base-game roster: Pico (slot 3) and Boyfriend (slot 4).
 */
class VSliceCharSelectSubState extends MusicBeatSubstate
{
	public static var selectedCharacter:String = 'bf';

	var cursorX:Int = 1;
	var cursorY:Int = 1;
	var grid:Array<String> = [null, null, null, null, null, null, null, null, null];
	var gridPlayers:Map<String, VSlicePlayerData> = new Map();	
	var playerIcons:Array<FlxSprite> = [];	
	var lockSprites:Array<FlxAnimate> = [];
	var cursor:FlxSprite;
	var cursorBlue:FlxSprite;
	var cursorDarkBlue:FlxSprite;
	var confirmed:FlxSprite;
	var denied:FlxSprite;
	var character:FlxAnimate;
	var companion:FlxAnimate;
	var nameTag:FlxSprite;
	var nameLabel:FlxText;	
	var introLocked:Bool = false;
	var closing:Bool = false;

	var baseX:Float = 450;
	var baseY:Float = 120;
	var cellW:Float = 107;
	var cellH:Float = 127;

	public function new()
	{
		super();
		selectedCharacter = FreeplayState.selectedCharacter;
		buildCharacterGrid();
		var selectedPos:Int = grid.indexOf(selectedCharacter);
		if (selectedPos < 0)
		{
			selectedPos = grid.indexOf('bf');
			if (selectedPos < 0) selectedPos = firstAvailablePosition();
			if (selectedPos >= 0) selectedCharacter = grid[selectedPos];
		}
		if (selectedPos < 0) selectedPos = 4;
		cursorX = (selectedPos % 3) - 1;
		cursorY = Std.int(selectedPos / 3) - 1;
	}

	function buildCharacterGrid():Void
	{
		var players:Array<VSlicePlayerData> = VSlicePlayerRegistry.listCharacterSelectPlayers();
		var nextFree:Int = 0;
		for (player in players)
		{
			var position:Int = player.getCharacterSelectPosition();
			if (position < 0 || position >= 9 || grid[position] != null)
			{
				while (nextFree < 9 && grid[nextFree] != null) nextFree++;
				position = nextFree;
			}
			if (position < 0 || position >= 9) continue;
			grid[position] = player.id;
			gridPlayers.set(player.id, player);
		}
		// Keep the two built-in entries reachable even if a third-party registry
		// accidentally occupies their preferred slot or omits its Char Select data.
		for (id in ['pico', 'bf'])
		{
			if (grid.indexOf(id) >= 0) continue;
			var player = VSlicePlayerRegistry.get(id);
			if (player == null) continue;
			var slot:Int = player.getCharacterSelectPosition();
			if (slot < 0 || slot >= 9 || grid[slot] != null)
			{
				slot = firstAvailablePosition();
			}
			if (slot >= 0)
			{
				grid[slot] = id;
				gridPlayers.set(id, player);
			}
		}
	}

	function firstAvailablePosition():Int
	{
		for (i in 0...grid.length) if (grid[i] == null) return i;
		return -1;
	}

	override public function create():Void
	{
		super.create();
		introLocked = true;

		var bg = new FlxSprite(-153, -140).loadGraphic(Paths.image('charSelect/charSelectBG'));
		bg.scrollFactor.set(0.1, 0.1);
		add(bg);

		var crowd = createAtlas('charSelect/crowd', 0, 0, 1.0);
		loopAtlas(crowd);
		crowd.scrollFactor.set(0.3, 0.3);
		add(crowd);

		var stage = createAtlas('charSelect/charSelectStage', -2, 1, 1.0);
		loopAtlas(stage);
		add(stage);

		var curtains = new FlxSprite(-212, -99).loadGraphic(Paths.image('charSelect/curtains'));
		curtains.scrollFactor.set(1.4, 1.4);
		add(curtains);

		var speakers = createAtlas('charSelect/charSelectSpeakers', -10, 0, 1.05);
		loopAtlas(speakers);
		speakers.scrollFactor.set(1.8, 1.8);
		add(speakers);

		var lightLeft = new FlxSprite(800, 250).loadGraphic(Paths.image('charSelect/charLight'));
		lightLeft.alpha = 0.8;
		add(lightLeft);
		var lightRight = new FlxSprite(180, 240).loadGraphic(Paths.image('charSelect/charLight'));
		lightRight.alpha = 0.8;
		add(lightRight);

		var dipshitBlur = new FlxSprite(419, -65);
		dipshitBlur.frames = Paths.getSparrowAtlas('charSelect/dipshitBlur');
		dipshitBlur.animation.addByPrefix('idle', 'CHOOSE vertical offset instance 1', 24, true);
		dipshitBlur.animation.play('idle');
		dipshitBlur.blend = BlendMode.ADD;
		add(dipshitBlur);

		var dipshitBacking = new FlxSprite(423, -17);
		dipshitBacking.frames = Paths.getSparrowAtlas('charSelect/dipshitBacking');
		dipshitBacking.animation.addByPrefix('idle', 'CHOOSE horizontal offset instance 1', 24, true);
		dipshitBacking.animation.play('idle');
		dipshitBacking.blend = BlendMode.ADD;
		add(dipshitBacking);

		var choose = new FlxSprite(426, -13).loadGraphic(Paths.image('charSelect/chooseDipshit'));
		add(choose);
		dipshitBlur.y += 220;
		dipshitBacking.y += 210;
		choose.y += 200;
		FlxTween.tween(dipshitBlur, {y: dipshitBlur.y - 220}, 1.2, {ease: FlxEase.expoOut});
		FlxTween.tween(dipshitBacking, {y: dipshitBacking.y - 210}, 1.1, {ease: FlxEase.expoOut});
		FlxTween.tween(choose, {y: choose.y - 200}, 1.0, {ease: FlxEase.expoOut});

		var foreground = new FlxSprite(-125, 170).loadGraphic(Paths.image('charSelect/foregroundBlur'));
		foreground.blend = BlendMode.MULTIPLY;
		add(foreground);

		// Name bar and text are replaced when the selected character changes.
		var nameBar = createAtlas('charSelect/barThing', 0, 0, 1.0);
		loopAtlas(nameBar);
		nameBar.blend = BlendMode.MULTIPLY;
		nameBar.scale.x = 2.5;
		add(nameBar);
		nameBar.y += 80;
		FlxTween.tween(nameBar, {y: nameBar.y - 80}, 1.3, {ease: FlxEase.expoOut});

		companion = new FlxAnimate();
		character = new FlxAnimate();
		character.anim.onComplete.add(onCharacterAnimationFinished);
		add(companion);
		add(character);

		// Character icons are driven by registry IDs instead of hardcoded slots.
		for (slot in 0...9)
		{
			var characterId:String = grid[slot];
			if (characterId != null)
			{
				var icon = loadCharacterIcon(characterId, slot);
				if (icon != null)
				{
					playerIcons.push(icon);
					add(icon);
				}
				continue;
			}
			var lock = new FlxAnimate();
			try
			{
				Paths.loadAnimateAtlas(lock, 'charSelect/lock');
				lock.x = baseX + (slot % 3) * cellW;
				lock.y = baseY + Std.int(slot / 3) * cellH;
				lock.offset.set(230, 110);
				lock.anim.play('idle', true);
				lock.visible = true;
				lockSprites.push(lock);
				add(lock);
			}
			catch (e:Dynamic)
			{
				lock.destroy();
				trace('Character Select lock atlas unavailable: ' + Std.string(e));
			}
		}

		// The V-Slice selector uses three offset copies of the same glowing frame.
		cursorDarkBlue = new FlxSprite().loadGraphic(Paths.image('charSelect/charSelector'));
		cursorDarkBlue.color = 0xFF3C74F7;
		cursorDarkBlue.blend = BlendMode.SCREEN;
		cursorBlue = new FlxSprite().loadGraphic(Paths.image('charSelect/charSelector'));
		cursorBlue.color = 0xFF3EBBFF;
		cursorBlue.blend = BlendMode.SCREEN;
		cursor = new FlxSprite().loadGraphic(Paths.image('charSelect/charSelector'));
		cursor.color = 0xFFFFCC00;
		add(cursorDarkBlue);
		add(cursorBlue);
		add(cursor);

		confirmed = new FlxSprite();
		confirmed.frames = Paths.getSparrowAtlas('charSelect/charSelectorConfirm');
		confirmed.animation.addByPrefix('idle', 'cursor ACCEPTED instance 1', 24, true);
		confirmed.animation.play('idle');
		confirmed.visible = false;
		add(confirmed);
		denied = new FlxSprite();
		denied.frames = Paths.getSparrowAtlas('charSelect/charSelectorDenied');
		denied.animation.addByPrefix('idle', 'cursor DENIED instance 1', 24, false);
		denied.animation.play('idle');
		denied.visible = false;
		add(denied);

		nameTag = new FlxSprite();
		add(nameTag);
		nameLabel = new FlxText(FlxG.width - 325, 50, 260, '', 24);
		nameLabel.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		nameLabel.visible = false;
		add(nameLabel);
		loadSelectedCharacter(false);

		updateCursor();
		new FlxTimer().start(0.45, function(_) introLocked = false);
	}

	function loadCharacterIcon(id:String, slot:Int):FlxSprite
	{
		var x:Float = baseX + (slot % 3) * cellW;
		var y:Float = baseY + Std.int(slot / 3) * cellH;
		var pixelPath:String = 'freeplay/icons/${id}pixel';
		var pixelPng:String = 'images/$pixelPath.png';
		var pixelXml:String = 'images/$pixelPath.xml';

		// V-Slice's Char Select uses the same pixel icon family as its Freeplay
		// capsules. XML-backed icons receive their idle/confirm animations.
		try
		{
			if (Paths.fileExists(pixelPng, AssetType.IMAGE))
			{
				var icon = new FlxSprite(x, y);
				if (Paths.fileExists(pixelXml, AssetType.TEXT))
				{
					icon.frames = Paths.getSparrowAtlas(pixelPath);
					icon.animation.addByPrefix('idle', 'idle0', 10, true);
					icon.animation.addByPrefix('confirm', 'confirm0', 10, false);
					icon.animation.addByPrefix('confirm-hold', 'confirm-hold0', 10, true);
					if (icon.animation.getByName('idle') != null) icon.animation.play('idle');
				}
				else
					icon.loadGraphic(Paths.image(pixelPath));
				icon.setGraphicSize(110, 110);
				icon.updateHitbox();
				icon.x += (cellW - icon.width) * 0.5;
				icon.y += (cellH - icon.height) * 0.5;
				icon.antialiasing = false;
				return icon;
			}
		}
		catch (e:Dynamic) trace('V-Slice pixel icon unavailable for $id: ' + Std.string(e));

		// Character-select-specific art is preferred over the legacy Psych icon.
		var candidates:Array<String> = ['charSelect/${id}Icon', 'freeplay/icons/$id', 'icons/icon-$id'];
		for (asset in candidates)
		{
			try
			{
				if (!Paths.fileExists('images/$asset.png', AssetType.IMAGE)) continue;
				var icon = new FlxSprite(x, y);
				var graphic = Paths.image(asset);
				if (asset.startsWith('icons/icon-') && graphic != null && graphic.width >= 2)
				{
					icon.loadGraphic(graphic, true, Std.int(graphic.width / 2), graphic.height);
					icon.animation.add('idle', [0], 10, false);
					icon.animation.add('confirm', [1], 10, false);
					icon.animation.play('idle');
					icon.scale.set(0.58, 0.58);
				}
				else
				{
					icon.loadGraphic(graphic);
					icon.setGraphicSize(110, 110);
				}
				icon.updateHitbox();
				icon.x += (cellW - icon.width) * 0.5;
				icon.y += (cellH - icon.height) * 0.5;
				icon.antialiasing = ClientPrefs.data.antialiasing;
				return icon;
			}
			catch (e:Dynamic) trace('Character Select icon unavailable for $id ($asset): ' + Std.string(e));
		}
		return null;
	}

	function createAtlas(path:String, x:Float, y:Float, scale:Float):FlxAnimate
	{
		var spr = new FlxAnimate();
		Paths.loadAnimateAtlas(spr, path);
		spr.x = x;
		spr.y = y;
		spr.scale.set(scale, scale);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function loopAtlas(spr:FlxAnimate):Void
	{
		try
		{
			spr.anim.play('');
			spr.anim.loopType = Loop;
		}
		catch (e:Dynamic) trace('Character Select atlas animation fallback: ' + Std.string(e));
	}

	function onCharacterAnimationFinished():Void
	{
		if (character == null || character.anim == null || character.anim.curSymbol == null) return;
		switch (character.anim.curSymbol.name)
		{
			case 'slidein':
				try character.anim.play('slidein idle point', true) catch (e:Dynamic)
				{
					try
					{
						character.anim.play('idle', true);
						character.anim.loopType = Loop;
					}
					catch (ignored:Dynamic) {}
				}
			case 'slidein idle point':
				try character.anim.play('idle', true) catch (e:Dynamic) {}
				character.anim.loopType = Loop;
			case 'deselect':
				try character.anim.play('deselect loop start', true) catch (e:Dynamic) {}
			default:
		}
	}

	function loadSelectedCharacter(playSlide:Bool):Void
	{
		var playerData:VSlicePlayerData = gridPlayers.get(selectedCharacter);
		var customCharacterAsset:String = playerData == null || playerData.charSelect == null ? '' : VSliceRegistryString(playerData.charSelect, 'characterAsset');
		var playerPath:String = customCharacterAsset.length > 0 ? customCharacterAsset : 'charSelect/' + selectedCharacter + 'Chill';
		var partnerPath:String = playerData == null ? (selectedCharacter == 'pico' ? 'charSelect/neneChill' : 'charSelect/gfChill') : playerData.getCompanionAsset();
		try
		{
			Paths.loadAnimateAtlas(character, playerPath);
			character.x = 0;
			character.y = 0;
			character.scale.set(1, 1);
			character.visible = true;
			character.anim.play(playSlide ? 'slidein' : 'idle', true);
			if (!playSlide) character.anim.loopType = Loop;
		}
		catch (e:Dynamic)
		{
			character.visible = false;
			trace('Could not load V-Slice character atlas ' + playerPath + ': ' + Std.string(e));
		}
		try
		{
			Paths.loadAnimateAtlas(companion, partnerPath);
			companion.x = 0;
			companion.y = 0;
			companion.scale.set(1, 1);
			companion.visible = true;
			companion.anim.play('idle', true);
			companion.anim.loopType = Loop;
		}
		catch (e:Dynamic) companion.visible = false;

		var knownTag:String = selectedCharacter == 'pico' ? 'charSelect/picoNametag' : selectedCharacter == 'bf' ? 'charSelect/boyfriendNametag' : '';
		var customTag:String = playerData == null || playerData.charSelect == null ? '' : VSliceRegistryString(playerData.charSelect, 'nametagAsset');
		if (customTag.length > 0) knownTag = customTag;
		else if (knownTag.length == 0 && Paths.fileExists('images/charSelect/${selectedCharacter}Nametag.png', AssetType.IMAGE))
			knownTag = 'charSelect/${selectedCharacter}Nametag';
		if (nameTag != null) nameTag.visible = false;
		if (nameLabel != null) nameLabel.visible = false;
		if (knownTag.length > 0)
		{
			try
			{
				if (nameTag == null) return;
				nameTag.loadGraphic(Paths.image(knownTag));
				nameTag.x = FlxG.width - 330;
				nameTag.y = 45;
				nameTag.scale.set(0.77, 0.77);
				nameTag.updateHitbox();
				nameTag.visible = true;
			}
			catch (e:Dynamic) trace('Character Select nametag unavailable ($knownTag): ' + Std.string(e));
		}
		if (selectedCharacter != 'bf' && selectedCharacter != 'pico' && nameLabel != null)
		{
			nameLabel.text = playerData == null ? selectedCharacter : playerData.name;
			nameLabel.visible = true;
		}
	}

	function VSliceRegistryString(data:Dynamic, field:String):String
	{
		if (data == null) return '';
		var value:Dynamic = Reflect.field(data, field);
		return value == null ? '' : Std.string(value);
	}

	function updateCursor():Void
	{
		var x = (FlxG.width * 0.5) + cursorX * 110 - (cursor.width * 0.5) - 16;
		var y = (FlxG.height * 0.5) + cursorY * 110 - (cursor.height * 0.5) - 48;
		for (spr in [cursor, cursorBlue, cursorDarkBlue]) spr.setPosition(x, y);
	}

	function moveCursor(dx:Int, dy:Int):Void
	{
		cursorX = Std.int(FlxMath.bound(cursorX + dx, -1, 1));
		cursorY = Std.int(FlxMath.bound(cursorY + dy, -1, 1));
		var pos = (cursorY + 1) * 3 + (cursorX + 1);
		if (grid[pos] != null)
		{
			selectedCharacter = grid[pos];
			loadSelectedCharacter(true);
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.5);
		}
		updateCursor();
	}

	function confirmSelection():Void
	{
		var pos = (cursorY + 1) * 3 + (cursorX + 1);
		if (grid[pos] == null)
		{
			denied.setPosition(cursor.x - 2, cursor.y - 4);
			denied.visible = true;
			denied.animation.play('idle', true);
			FlxG.sound.play(Paths.sound('cancelMenu'));
			return;
		}
		FreeplayState.selectedCharacter = selectedCharacter;
		confirmed.setPosition(cursor.x - 2, cursor.y - 4);
		confirmed.visible = true;
		confirmed.animation.play('idle', true);
		FlxG.sound.play(Paths.sound('confirmMenu'));
		closing = true;
		new FlxTimer().start(0.28, function(_) close());
	}

	override public function update(elapsed:Float):Void
	{
		if (!closing && !introLocked)
		{
			if (controls.BACK)
			{
				closing = true;
				FreeplayState.selectedCharacter = selectedCharacter;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				new FlxTimer().start(0.2, function(_) close());
			}
			else
			{
				if (controls.UI_LEFT_P) moveCursor(-1, 0);
				if (controls.UI_RIGHT_P) moveCursor(1, 0);
				if (controls.UI_UP_P) moveCursor(0, -1);
				if (controls.UI_DOWN_P) moveCursor(0, 1);

				#if mobile
				if (mobile.TouchInput.justSwiped('ui_left')) moveCursor(-1, 0);
				if (mobile.TouchInput.justSwiped('ui_right')) moveCursor(1, 0);
				if (mobile.TouchInput.justSwiped('ui_up')) moveCursor(0, -1);
				if (mobile.TouchInput.justSwiped('ui_down')) moveCursor(0, 1);
				#end

				if (controls.ACCEPT) confirmSelection();
				#if mobile
				if (mobile.TouchInput.justTapped())
				{
					var tx = mobile.TouchInput.tapX;
					var ty = mobile.TouchInput.tapY;
					var gx = Std.int((tx - baseX) / cellW);
					var gy = Std.int((ty - baseY) / cellH);
					if (gx >= 0 && gx <= 2 && gy >= 0 && gy <= 2)
					{
						cursorX = gx - 1;
						cursorY = gy - 1;
						var target = grid[gy * 3 + gx];
						if (target != null) { selectedCharacter = target; loadSelectedCharacter(true); }
						updateCursor();
						mobile.TouchInput.consumeTap();
						confirmSelection();
					}
				}
				#end
			}
		}
		super.update(elapsed);
	}

	override public function destroy():Void
	{
		#if mobile
		mobile.TouchInput.blockGestures = false;
		#end
		super.destroy();
	}
}
