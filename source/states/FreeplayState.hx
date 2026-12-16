
package states;

import backend.WeekData;
import backend.Highscore;
import backend.Song;
import backend.vslice.VSlicePlayerRegistry;
import backend.vslice.VSliceRegistry;
import backend.vslice.VSlicePlayerData;
import backend.vslice.VSliceFreeplayStyleRegistry;
import backend.vslice.VSliceFreeplayStyleData;
import backend.vslice.VSliceFreeplayMeta;
import backend.vslice.VSliceAlbumRegistry;
import backend.vslice.VSliceAlbumData;

import objects.HealthIcon;
import objects.MusicPlayer;
import objects.vslice.VSliceBackingCard;
import objects.vslice.VSliceSongCapsule;
import substates.vslice.VSliceCharSelectSubState;

import options.GameplayChangersSubstate;
import substates.ResetScoreSubState;

import flixel.math.FlxMath;
import flxanimate.FlxAnimate;
import flxanimate.data.AnimationData.Loop;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxDestroyUtil;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.FlxBasic;
import objects.vslice.VSliceAngleMask;

import openfl.utils.Assets;
import openfl.utils.AssetType;
import haxe.Json;

#if sys
import sys.FileSystem;
#end

class FreeplayState extends MusicBeatState
{
	/** Character selected by the V-Slice Character Select port. */
	public static var selectedCharacter:String = 'bf';

	var vSliceEnabled:Bool = true;
	var vSliceCard:VSliceBackingCard;
	var vSliceDJ:FlxAnimate;
	var vSliceBuiltCharacter:String = '';
	var vSliceCharSelectOpened:Bool = false;
	var vSliceCapsules:FlxTypedGroup<VSliceSongCapsule>;
	var vSliceTitle:FlxText;
	var vSliceHint:FlxText;
	var oldCharButton:FlxText;
	var activePlayer:VSlicePlayerData;
	var activeStyle:VSliceFreeplayStyleData;
	var albumCover:FlxSprite;
	var albumTitle:FlxText;
	var albumArtists:FlxText;
	var vsWeekTexts:Array<FlxText> = [];
	var vsRatingTexts:Array<FlxText> = [];
	var vsNewTags:Array<FlxText> = [];
	var vsPixelIcons:Array<FlxSprite> = [];
	var characterBeforeSelect:String = 'bf';

	// ---- Medidas copiadas de funkin.ui.freeplay.FreeplayState (Shadow Slice) ----
	static inline var VS_BASE_WIDTH:Float = 1280;
	static inline var VS_DJ_POS_MULTI:Float = 0.44;
	static inline var VS_SONGS_POS_MULTI:Float = 0.75;
	static inline var VS_CAPSULE_STEP:Float = 91; // capsule.height * 0.8 + 10
	static final VS_DIGITS:Array<String> = ['ZERO', 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT', 'NINE'];

	var vsIntroDone:Bool = false;
	var vsExiting:Bool = false;
	var vsOverhang:FlxSprite;
	var vsTitleBg:FlxSprite;
	var vsHudObjs:Array<FlxSprite> = [];
	var vsHighscoreSpr:FlxSprite;
	var vsClearBox:FlxSprite;
	var vsScoreNums:Array<FlxSprite> = [];
	var vsScoreShown:Int = -1;
	var vsCompletion:FlxText;
	var vsDiffSprite:FlxSprite;
	var vsDiffKey:String = null;
	var vsDiffLeft:FlxSprite;
	var vsDiffRight:FlxSprite;
	var vsDots:Array<FlxSprite> = [];
	var vsDotsKey:String = '';
	var vsDotIndex:Int = -1;
	var vsDotsAsset:Null<Bool> = null;
	var vsAngleMask:VSliceAngleMask;
	var vsBlackOverlay:FlxSprite;
	var vsHintTimer:Float = 0;
	var vsSpamTimer:Float = 0;
	var vsSpamming:Bool = false;
	var songs:Array<SongMetadata> = [];

	var selector:FlxText;
	private static var curSelected:Int = 0;
	var lerpSelected:Float = 0;
	var curDifficulty:Int = -1;
	private static var lastDifficultyName:String = Difficulty.getDefault();

	var selectedDifficulties:Array<FreeplayDifficulty> = [];

	var scoreBG:FlxSprite;
	var scoreText:FlxText;
	var diffText:FlxText;
	var lerpScore:Int = 0;
	var lerpRating:Float = 0;
	var intendedScore:Int = 0;
	var intendedRating:Float = 0;

	private var grpSongs:FlxTypedGroup<Alphabet>;
	private var curPlaying:Bool = false;

	private var iconArray:Array<HealthIcon> = [];

	var bg:FlxSprite;
	var intendedColor:Int;

	var missingTextBG:FlxSprite;
	var missingText:FlxText;

	var bottomString:String;
	var bottomText:FlxText;
	var bottomBG:FlxSprite;

	var player:MusicPlayer;

	var instPlaying:Int = -1;
	var instPlayingChart:String = null;

	public static var vocals:FlxSound = null;
	public static var opponentVocals:FlxSound = null;

	// -------------------------------------------------------------------------
	// INFORMACIÓN COMPARTIDA CON PAUSESUBSTATE
	// -------------------------------------------------------------------------

	public static var currentCustomDifficulty:String = null;
	public static var currentCustomChart:String = null;
	public static var currentCustomFolder:String = null;
	public static var currentFreeplaySong:String = null;

	// Información completa de las dificultades detectadas para la canción.
	public static var pauseDifficultyNames:Array<String> = [];
	public static var pauseDifficultyCharts:Array<String> = [];
	public static var pauseDifficultyFolders:Array<String> = [];
	public static var pauseDifficultyCustom:Array<Bool> = [];
	public static var pauseDifficultyBase:Array<Int> = [];

	public static var pauseCurrentDifficulty:Int = 0;
	public static var pauseModDirectory:String = "";

	var holdTime:Float = 0;
	var stopMusicPlay:Bool = false;

	override function create()
	{
		persistentUpdate = true;
		vSliceEnabled = !ClientPrefs.data.oldFreeplayMenu;
		PlayState.isStoryMode = false;

		// Freeplay clásico: el personaje activo es el que se eligió en el Character Select normal
		// (hendrix.vslice.charSelect.CharSelectSubState), que lo guarda en VsliceOptions.LAST_MOD.
		if (!vSliceEnabled)
			selectedCharacter = hendrix.compatibility.VsliceOptions.LAST_MOD.char_name;

		WeekData.reloadWeekFiles(false);
		// The registry is mod-aware. Clear cached entries when returning from
		// another mod so the new mod's player/style/album overrides take effect.
		VSlicePlayerRegistry.clearCache();
		VSliceFreeplayStyleRegistry.clearCache();
		VSliceAlbumRegistry.clearCache();
		refreshRegistryCharacterData();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		if (WeekData.weeksList.length < 1)
		{
			FlxTransitionableState.skipNextTransIn = true;
			persistentUpdate = false;

			MusicBeatState.switchState(new states.ErrorState(
				"NO WEEKS ADDED FOR FREEPLAY\n\nPress ACCEPT to go to the Week Editor Menu.\nPress BACK to return to Main Menu.",
				function() MusicBeatState.switchState(new states.editors.WeekEditorState()),
				function() MusicBeatState.switchState(new states.MainMenuState())
			));
			return;
		}

		for (i in 0...WeekData.weeksList.length)
		{
			if (weekIsLocked(WeekData.weeksList[i]))
				continue;

			var leWeek:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);

			WeekData.setDirectoryFromWeek(leWeek);

			for (song in leWeek.songs)
			{
				var colors:Array<Int> = song[2];

				if (colors == null || colors.length < 3)
					colors = [146, 113, 253];

				addSong(
					song[0],
					i,
					song[1],
					FlxColor.fromRGB(colors[0], colors[1], colors[2])
				);
			}
		}

		// Oculta una entrada Erect duplicada si existe la canción base.
		// No oculta canciones Erect independientes sin canción base.
		var baseSongNames:Array<String> = [];

		for (song in songs)
			baseSongNames.push(Paths.formatToSongPath(song.songName));

		var filteredSongs:Array<SongMetadata> = [];

		for (song in songs)
		{
			var songPath:String = Paths.formatToSongPath(song.songName);

			if (songPath.endsWith("-erect"))
			{
				var baseName:String = songPath.substr(
					0,
					songPath.length - "-erect".length
				);

				if (baseSongNames.contains(baseName))
					continue;
			}

			filteredSongs.push(song);
		}

		songs = filteredSongs;

		// V-Slice player ownership rules: characters may show only their own
		// tagged songs, or also unowned songs when showUnownedChars is enabled.
		// En el Freeplay clásico (Old Freeplay Menu) también se cambia de personaje con TAB / tocando
		// el icono, y la lista de canciones cambia con el personaje. Ahí las canciones sin dueño
		// se muestran siempre, para que los mods sin metadata de V-Slice no queden vacíos.
		if (activePlayer != null)
		{
			var playerId:String = activePlayer.id;
			var showUnowned:Bool = vSliceEnabled ? activePlayer.showUnownedChars : true;
			songs = songs.filter(function(song:SongMetadata)
			{
				var owner:String = song.meta.freeplayCharacter;
				if (showUnowned) return owner == '' || owner == playerId;
				return owner != '' && owner == playerId;
			});
		}

		Mods.loadTopMod();

		if (songs.length == 0)
		{
			FlxTransitionableState.skipNextTransIn = true;
			persistentUpdate = false;

			MusicBeatState.switchState(new states.ErrorState(
				"No songs available for Freeplay.",
				function() MusicBeatState.switchState(new states.editors.WeekEditorState()),
				function() MusicBeatState.switchState(new states.MainMenuState())
			));
			return;
		}

		bg = new FlxSprite();
		if (!vsLoadFreeplayBackground(bg, vSliceEnabled ? vSliceBackgroundPath() : 'menuDesat'))
			bg.makeGraphic(1, 1, 0xFF171722);
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.screenCenter();
		add(bg);
		mobile.WideScreen.fit(bg);

		// V-Slice/V-Slice backing-card art is deliberately inserted below the
		// song list so Psych's existing selection / chart logic remains intact.
		if (vSliceEnabled)
		{
			vSliceCard = buildVSliceBackingCard();
			if (vSliceCard != null) insert(members.indexOf(bg) + 1, vSliceCard);

			albumCover = new FlxSprite();
			albumCover.antialiasing = ClientPrefs.data.antialiasing;
			albumCover.visible = false;
			add(albumCover);
			albumTitle = new FlxText(FlxG.width - 300, FlxG.height - 72, 270, '', 18);
			albumTitle.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			albumTitle.visible = false;
			add(albumTitle);
			albumArtists = new FlxText(FlxG.width - 300, FlxG.height - 48, 270, '', 12);
			albumArtists.setFormat(Paths.font('vcr.ttf'), 12, 0xFFCCCCCC, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			albumArtists.visible = false;
			add(albumArtists);

			vSliceCapsules = new FlxTypedGroup<VSliceSongCapsule>();
			for (i in 0...songs.length)
			{
				var capsule = new VSliceSongCapsule(activeStyle != null ? activeStyle.capsuleAsset : null);
				capsule.ID = i;
				vSliceCapsules.add(capsule);
			}
			var capsuleLayer:Int = vSliceCard != null ? members.indexOf(vSliceCard) + 1 : members.indexOf(bg) + 1;
			insert(Std.int(Math.max(0, capsuleLayer)), vSliceCapsules);
		}

		grpSongs = new FlxTypedGroup<Alphabet>();
		add(grpSongs);

		// V-Slice capsule metadata: the week label and difficulty rating are
		// separate from the song title, matching the small information strip
		// along the bottom/right edge of each capsule.
		if (vSliceEnabled)
		{
			for (i in 0...songs.length)
			{
				var weekText = new FlxText(0, 0, 180, songs[i].meta.freeplayWeekName.toUpperCase(), 12);
				weekText.setFormat(Paths.font('vcr.ttf'), 12, 0xFFB8B8C8, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				weekText.borderSize = 1;
				weekText.visible = false;
				vsWeekTexts.push(weekText);
				add(weekText);

				var rating:String = songs[i].meta.songRating < 0 ? '' : (songs[i].meta.songRating < 10 ? '0' : '') + songs[i].meta.songRating;
				var ratingText = new FlxText(0, 0, 42, rating, 16);
				ratingText.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				ratingText.borderSize = 1;
				ratingText.visible = false;
				vsRatingTexts.push(ratingText);
				add(ratingText);

				var newTag = new FlxText(0, 0, 54, 'NEW', 13);
				newTag.setFormat(Paths.font('vcr.ttf'), 13, 0xFFFFE36B, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				newTag.borderSize = 1;
				newTag.visible = false;
				vsNewTags.push(newTag);
				add(newTag);
			}
		}

		for (i in 0...songs.length)
		{
			var songText:Alphabet = new Alphabet(90, 320, songs[i].songName, true);
			songText.targetY = i;
			grpSongs.add(songText);

			songText.scaleX = Math.min(1, 980 / songText.width);
			songText.snapToPosition();

			Mods.currentModDirectory = songs[i].folder;

			var icon:HealthIcon = new HealthIcon(songs[i].songCharacter);
			if (!vSliceEnabled) icon.sprTracker = songText;

			songText.visible = songText.active = songText.isMenuItem = false;
			icon.visible = icon.active = false;

			iconArray.push(icon);
			add(icon);
			var pixelIcon:FlxSprite = vSliceEnabled ? createPSSongIcon(songs[i].songCharacter) : null;
			vsPixelIcons.push(pixelIcon);
			if (pixelIcon != null) add(pixelIcon);
		}

		WeekData.setDirectoryFromWeek();

		scoreText = new FlxText(FlxG.width * 0.7, 5, 0, "", 32);
		scoreText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, RIGHT);

		scoreBG = new FlxSprite(scoreText.x - 6, 0).makeGraphic(1, 66, 0xFF000000);
		scoreBG.alpha = 0.6;
		add(scoreBG);

		diffText = new FlxText(scoreText.x, scoreText.y + 36, 0, "", 24);
		diffText.font = scoreText.font;
		add(diffText);

		add(scoreText);

		missingTextBG = new FlxSprite().makeGraphic(
			FlxG.width,
			FlxG.height,
			FlxColor.BLACK
		);
		missingTextBG.alpha = 0.6;
		missingTextBG.visible = false;
		add(missingTextBG);

		missingText = new FlxText(50, 0, FlxG.width - 100, '', 24);
		missingText.setFormat(
			Paths.font("vcr.ttf"),
			24,
			FlxColor.WHITE,
			CENTER,
			FlxTextBorderStyle.OUTLINE,
			FlxColor.BLACK
		);
		missingText.scrollFactor.set();
		missingText.visible = false;
		add(missingText);

		if (curSelected >= songs.length || curSelected < 0)
			curSelected = 0;

		bg.color = vSliceEnabled ? FlxColor.WHITE : songs[curSelected].color;
		intendedColor = bg.color;
		lerpSelected = curSelected;

		curDifficulty = Math.round(
			Math.max(0, Difficulty.defaultList.indexOf(lastDifficultyName))
		);

		bottomBG = new FlxSprite(0, FlxG.height - 26)
			.makeGraphic(FlxG.width, 26, 0xFF000000);
		bottomBG.alpha = 0.6;
		add(bottomBG);

		#if mobile
		var leText:String = Language.getPhrase(
			"freeplay_tip_mobile",
			"Tap a song to select it, tap again to play / Drag to scroll / Swipe sideways or tap the difficulty to change it."
		);
		#else
		var leText:String = Language.getPhrase(
			"freeplay_tip",
			"Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy."
		);
		if (!vSliceEnabled)
			leText += Language.getPhrase("freeplay_tip_character", " / Press TAB to change character");
		#end

		bottomString = leText;

		var size:Int = 16;
		bottomText = new FlxText(
			bottomBG.x,
			bottomBG.y + 4,
			FlxG.width,
			leText,
			size
		);
		bottomText.setFormat(Paths.font("vcr.ttf"), size, FlxColor.WHITE, CENTER);
		bottomText.scrollFactor.set();
		add(bottomText);

		// Freeplay clásico: botón para cambiar de personaje (en móvil no hay TAB ni DJ al que tocar).
		if (!vSliceEnabled)
		{
			oldCharButton = new FlxText(FlxG.width - 260, 8, 250, 'CHARACTER: ' + selectedCharacter.toUpperCase(), 18);
			oldCharButton.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			oldCharButton.borderSize = 1.5;
			oldCharButton.scrollFactor.set();
			add(oldCharButton);
		}

		player = new MusicPlayer(this);
		add(player);

		if (vSliceEnabled)
			createVSliceHUD();

		#if mobile
		createTouchButtons();
		#end

		changeSelection(0, false);
		updateTexts();
		if (vSliceEnabled)
		{
			// Las cápsulas entran desde la derecha (como en Shadow Slice).
			updateVSliceCapsules(0, true);
			for (capsule in vSliceCapsules.members)
				if (capsule != null) capsule.x = FlxG.width + 60;

			// La intro termina cuando acaba la animación 'Intro' del DJ.
			if (vSliceDJ == null)
				vsFinishIntro();
			else
				new FlxTimer().start(3.0, function(_) vsFinishIntro());
		}

		super.create();
	}

	function buildVSliceBackingCard():VSliceBackingCard
	{
		try
		{
			return new VSliceBackingCard(selectedCharacter, activePlayer != null ? activePlayer.freeplayDJ : null);
		}
		catch (e:Dynamic)
		{
			trace('Freeplay backing-card assets unavailable; using safe fallback: ' + Std.string(e));
			return null;
		}
	}

	function vsLoadFreeplayBackground(target:FlxSprite, preferred:String):Bool
	{
		var candidates:Array<String> = [];
		if (preferred != null && preferred.length > 0) candidates.push(preferred);
		for (candidate in ['freeplay/freeplayBGdad', 'freeplay/freeplayBGdadPico', 'menuDesat'])
			if (!candidates.contains(candidate)) candidates.push(candidate);
		for (candidate in candidates)
		{
			try
			{
				var graphic = Paths.image(candidate);
				if (graphic == null) continue;
				target.loadGraphic(graphic);
				return true;
			}
			catch (e:Dynamic) trace('Freeplay background unavailable ($candidate): ' + Std.string(e));
		}
		return false;
	}

	function refreshRegistryCharacterData():Void
	{
		activePlayer = VSlicePlayerRegistry.get(selectedCharacter);
		activeStyle = VSliceFreeplayStyleRegistry.get(activePlayer != null ? activePlayer.freeplayStyle : selectedCharacter);
	}

	function vSliceBackgroundPath():String
	{
		if (activeStyle != null && activeStyle.bgAsset != null && activeStyle.bgAsset.length > 0 && vsHasImage(activeStyle.bgAsset))
			return activeStyle.bgAsset;

		return selectedCharacter == 'pico'
			? 'freeplay/freeplayBGweek1-pico'
			: 'freeplay/freeplayBGweek1-bf';
	}

	function createPSSongIcon(characterId:String):FlxSprite
	{
		if (characterId == null || characterId.length == 0) return null;
		var char:String = characterId;
		if (StringTools.startsWith(char, 'icon-')) char = char.substr(5);
		var asset:String = 'freeplay/icons/${char}pixel';
		try
		{
			if (!Paths.fileExists('images/$asset.png', AssetType.IMAGE)) return null;
			var icon = new FlxSprite();
			if (Paths.fileExists('images/$asset.xml', AssetType.TEXT))
			{
				icon.frames = Paths.getSparrowAtlas(asset);
				icon.animation.addByPrefix('idle', 'idle0', 10, true);
				icon.animation.addByPrefix('confirm', 'confirm0', 10, false);
				icon.animation.addByPrefix('confirm-hold', 'confirm-hold0', 10, true);
				if (icon.animation.getByName('idle') != null) icon.animation.play('idle');
			}
			else
				icon.loadGraphic(Paths.image(asset));
			icon.setGraphicSize(46, 46);
			icon.updateHitbox();
			icon.antialiasing = false;
			return icon;
		}
		catch (e:Dynamic)
		{
			trace('V-Slice Freeplay icon unavailable for $characterId: ' + Std.string(e));
			return null;
		}
	}

	function createVSliceDJ(?skipIntro:Bool = false):Void
	{
		if (vSliceDJ != null)
		{
			remove(vSliceDJ, true);
			vSliceDJ.destroy();
		}
		vSliceDJ = new FlxAnimate();
		try
		{
			var defaultDJPath:String = selectedCharacter == 'pico' ? 'freeplay/freeplay-pico' : 'freeplay/freeplay-boyfriend';
			var djPath:String = VSliceRegistry.getString(activePlayer != null ? activePlayer.freeplayDJ : null, 'assetPath', defaultDJPath);
			Paths.loadAnimateAtlas(vSliceDJ, djPath);
			// Boyfriend's player data sets useAnimatePosition=true; Pico uses
			// the regular stage position from BaseFreeplayDJ.resetPosition().
			// Igual que BaseFreeplayDJ.resetPosition() de Shadow Slice.
			var djX:Float = vsCutout() * VS_DJ_POS_MULTI;
			if (selectedCharacter == 'pico')
			{
				vSliceDJ.x = djX + 640;
				vSliceDJ.y = 366;
			}
			else
			{
				// Custom registry players use the standard Boyfriend-card anchor
				// unless their own animation offsets reposition the atlas.
				vSliceDJ.x = djX;
				vSliceDJ.y = 0;
			}
			vSliceDJ.scale.set(1, 1);
			vSliceDJ.antialiasing = ClientPrefs.data.antialiasing;
			vSliceDJ.anim.onComplete.add(function()
			{
				if (vSliceDJ == null || vSliceDJ.anim.curSymbol == null) return;
				var introPrefix:String = getPlayerDJAnimationPrefix('intro', 'Intro');
				var currentName:String = vSliceDJ.anim.curSymbol.name.toLowerCase();
				if (currentName == introPrefix.toLowerCase() || currentName == 'intro')
				{
					playVSliceDJAnimation('idle', 'Idle');
					vSliceDJ.anim.loopType = Loop;
					vsFinishIntro();
				}
			});
			playVSliceDJAnimation(skipIntro ? 'idle' : 'intro', skipIntro ? 'Idle' : 'Intro');
			if (skipIntro && vSliceDJ.anim.curSymbol != null) vSliceDJ.anim.loopType = Loop;
			// En Shadow Slice el DJ va justo encima del backing card y debajo de las cápsulas.
			var djIndex:Int = vSliceCard != null ? members.indexOf(vSliceCard) : -1;
			if (djIndex >= 0) insert(djIndex + 1, vSliceDJ);
			else add(vSliceDJ);
			vSliceBuiltCharacter = selectedCharacter;
		}
		catch (e:Dynamic)
		{
			trace('Unable to load V-Slice Freeplay DJ atlas: ' + Std.string(e));
			vSliceDJ.destroy();
			vSliceDJ = null;
			vSliceBuiltCharacter = selectedCharacter;
		}
	}

	function getPlayerDJAnimationPrefix(logicalName:String, fallbackName:String = ''):String
	{
		var animations:Dynamic = activePlayer == null || activePlayer.freeplayDJ == null ? null : Reflect.field(activePlayer.freeplayDJ, 'animations');
		if (Std.isOfType(animations, Array))
		{
			for (entry in (cast animations:Array<Dynamic>))
				if (entry != null && VSliceRegistry.getString(entry, 'name').toLowerCase() == logicalName.toLowerCase())
					return VSliceRegistry.getString(entry, 'prefix', fallbackName);
		}
		return fallbackName.length > 0 ? fallbackName : logicalName;
	}

	function playVSliceDJAnimation(logicalName:String, fallbackName:String):Void
	{
		if (vSliceDJ == null || vSliceDJ.anim == null) return;
		var prefix:String = getPlayerDJAnimationPrefix(logicalName, fallbackName);
		var candidates:Array<String> = [prefix, fallbackName, logicalName, logicalName.toUpperCase()];
		var animations:Dynamic = activePlayer == null || activePlayer.freeplayDJ == null ? null : Reflect.field(activePlayer.freeplayDJ, 'animations');
		if (Std.isOfType(animations, Array))
		{
			for (entry in (cast animations:Array<Dynamic>))
			{
				if (entry == null || VSliceRegistry.getString(entry, 'name').toLowerCase() != logicalName.toLowerCase()) continue;
				var offsets:Dynamic = Reflect.field(entry, 'offsets');
				if (Std.isOfType(offsets, Array))
				{
					var values:Array<Dynamic> = cast offsets;
					if (values.length >= 2)
						vSliceDJ.offset.set(Std.parseFloat(Std.string(values[0])), Std.parseFloat(Std.string(values[1])));
				}
				break;
			}
		}
		for (candidate in candidates)
		{
			if (candidate == null || candidate.length == 0) continue;
			try
			{
				vSliceDJ.anim.play(candidate, true);
				return;
			}
			catch (e:Dynamic) {}
		}
	}

	function updateVSliceCapsules(elapsed:Float = 0.0, snap:Bool = false):Void
	{
		if (vSliceCapsules == null) return;

		var cutout:Float = vsCutout();

		for (i in 0...vSliceCapsules.members.length)
		{
			var capsule = vSliceCapsules.members[i];
			if (capsule == null) continue;

			capsule.selected = i == curSelected;

			// Este port aún no inserta el elemento RANDOM de V-Slice: la primera
			// canción debe ocupar el primer slot y no dejar un hueco fantasma.
			var rel:Float = (i - curSelected);

			// SongMenuItem.intendedX / intendedY + offsets de changeSelection().
			var targetX:Float = 270 + (60 * Math.sin(rel)) + (cutout * VS_SONGS_POS_MULTI) + (capsule.width * 0.125);
			var targetY:Float = (rel * VS_CAPSULE_STEP) + 120;
			if (rel < 0) targetY -= 150; // 50 de offset + 100 "for good measure"
			else if (rel > 4) targetY += 10;

			if (snap)
			{
				capsule.x = targetX;
				capsule.y = targetY;
			}
			else
			{
				// SongMenuItem.update(): x con 0.256 y y con 0.192.
				capsule.x = vsSmooth(capsule.x, targetX, elapsed, 0.256);
				capsule.y = vsSmooth(capsule.y, targetY, elapsed, 0.192);
			}

			capsule.visible = capsule.y > -capsule.height && capsule.y < FlxG.height + 10;
		}
	}

	function updateVSliceAlbum():Void
	{
		if (albumCover == null || curSelected < 0 || curSelected >= songs.length) return;
		var albumId:String = songs[curSelected].meta.albumId;
		var album:VSliceAlbumData = VSliceAlbumRegistry.get(albumId);
		if (album == null || album.albumArtAsset == null || album.albumArtAsset.length == 0 || !vsHasImage(album.albumArtAsset))
		{
			albumCover.visible = false;
			albumTitle.visible = false;
			albumArtists.visible = false;
			return;
		}

		try
		{
			albumCover.loadGraphic(Paths.image(album.albumArtAsset));
			albumCover.setGraphicSize(Std.int(Math.min(210, FlxG.width * 0.16)));
			albumCover.updateHitbox();
			albumCover.x = FlxG.width - albumCover.width - 38;
			albumCover.y = FlxG.height - albumCover.height - 88;
			albumCover.angle = -4;
			albumCover.visible = true;
			albumTitle.text = album.name;
			albumTitle.y = FlxG.height - 72;
			albumTitle.visible = true;
			albumArtists.text = album.artists.join(', ');
			albumArtists.y = FlxG.height - 48;
			albumArtists.visible = true;
		}
		catch (e:Dynamic)
		{
			albumCover.visible = albumTitle.visible = albumArtists.visible = false;
			trace('Freeplay album art unavailable (' + album.albumArtAsset + '): ' + Std.string(e));
		}
	}

	function openNormalCharacterSelect():Void
	{
		persistentUpdate = false;
		FlxG.sound.music?.fadeOut(0.5, 0);
		FlxG.sound.play(Paths.sound('scrollMenu'));
		hendrix.vslice.charSelect.CharSelectSubState.returnToOldFreeplay = true;
		new FlxTimer().start(0.3, function(_) FlxG.switchState(new hendrix.vslice.charSelect.CharSelectSubState()));
	}

	function openVSliceCharacterSelect():Void
	{
		if (player.playingMusic || subState != null) return;

		// Freeplay clásico: usa el mismo Character Select que el Freeplay normal y vuelve a este menú.
		if (!vSliceEnabled)
		{
			openNormalCharacterSelect();
			return;
		}

		if (vSliceCard != null) vSliceCard.enterCharSelect();
		characterBeforeSelect = selectedCharacter;
		vSliceCharSelectOpened = true;
		if (vSliceDJ != null)
		{
			try vSliceDJ.anim.play('To Character Select', true) catch (e:Dynamic) {}
		}
		persistentUpdate = true;
		openSubState(new VSliceCharSelectSubState());
	}

	function refreshVSliceCharacter():Void
	{
		if (!vSliceEnabled || bg == null || vSliceBuiltCharacter == selectedCharacter) return;
		refreshRegistryCharacterData();
		if (!vsLoadFreeplayBackground(bg, vSliceBackgroundPath()))
			bg.makeGraphic(1, 1, 0xFF171722);
		vsLayoutBackingImage();
		bg.visible = true;

		if (vSliceCard != null)
		{
			remove(vSliceCard, true);
			vSliceCard.destroy();
		}
		vSliceCard = buildVSliceBackingCard();
		if (vSliceCard != null)
		{
			var backingIndex:Int = members.indexOf(bg);
			insert(backingIndex >= 0 ? backingIndex + 1 : 0, vSliceCard);
		}

		if (vSliceCapsules != null)
		{
			for (capsule in vSliceCapsules.members)
				if (capsule != null) capsule.reloadStyle(activeStyle != null ? activeStyle.capsuleAsset : null);
		}
		createVSliceDJ(true);
		new FlxTimer().start(0.65, function(_) if (vSliceCard != null) vSliceCard.introDone());
	}

	// -------------------------------------------------------------------------
	// SHADOW SLICE: HUD, INTRO Y SALIDA (solo se usa con el menú V-Slice)
	// -------------------------------------------------------------------------

	/** Equivale a CUTOUT_WIDTH de Shadow Slice (0 en 16:9). */
	function vsCutout():Float
	{
		return Math.max(0, FlxG.width - VS_BASE_WIDTH) / 1.5;
	}

	/** MathUtil.smoothLerpPrecision con precisión 1/100. */
	function vsSmooth(current:Float, target:Float, elapsed:Float, duration:Float):Float
	{
		if (current == target) return target;
		var result:Float = target + ((current - target) * Math.pow(0.01, elapsed / duration));
		return Math.abs(result - target) < 0.01 ? target : result;
	}

	function vsTryAtlas(key:String):FlxAtlasFrames
	{
		try
		{
			var frames:FlxAtlasFrames = Paths.getSparrowAtlas(key);
			return frames;
		}
		catch (e:Dynamic) {}

		return null;
	}

	function vsHasImage(key:String):Bool
	{
		try
		{
			return Paths.image(key) != null;
		}
		catch (e:Dynamic) {}

		return false;
	}

	function vsAddBelowCapsules(obj:FlxBasic):Void
	{
		var idx:Int = vSliceCapsules != null ? members.indexOf(vSliceCapsules) : -1;
		if (idx >= 0) insert(idx, obj);
		else add(obj);
	}

	function vsLayoutBackingImage():Void
	{
		// backingImage = create(pinkBack.width * 0.74, 0), setGraphicSize(0, FlxG.height + 1)
		bg.setGraphicSize(0, FlxG.height + 1);
		bg.updateHitbox();
		bg.x = (vSliceCard != null ? vSliceCard.pinkBack.width : FlxG.width / 1.5) * 0.74;
		bg.y = 0;
		bg.color = FlxColor.WHITE;
		if (vsAngleMask != null) vsAngleMask.extraColor = FlxColor.WHITE;
	}

	function createVSliceHUD():Void
	{
		var cutout:Float = vsCutout();
		var vcr:String = Paths.font('vcr.ttf');

		createVSliceDJ();

		// Backing image de Shadow Slice: a la derecha del card, con máscara en ángulo.
		vsLayoutBackingImage();
		bg.visible = false;

		vsBlackOverlay = new FlxSprite(FlxG.width).makeGraphic(Std.int(bg.width), Std.int(bg.height), FlxColor.BLACK);
		FlxTween.tween(vsBlackOverlay, {x: bg.x}, 0.7, {ease: FlxEase.quintOut});

		if (ClientPrefs.data.shaders)
		{
			vsAngleMask = new VSliceAngleMask();
			bg.shader = vsAngleMask;
			vsBlackOverlay.shader = vsAngleMask;
		}

		// Orden de Shadow Slice: DJ / dificultad < overlay negro < backing image < cápsulas.
		remove(bg, true);
		vsAddBelowCapsules(vsBlackOverlay);
		vsAddBelowCapsules(bg);

		bottomBG.visible = false;
		bottomText.visible = false;
		scoreBG.visible = false;

		// Barra negra superior ("overhang") que baja a y = -100.
		vsOverhang = new FlxSprite().makeGraphic(FlxG.width, 164, FlxColor.BLACK);
		vsOverhang.y = -vsOverhang.height;
		FlxTween.tween(vsOverhang, {y: -100}, 0.3, {ease: FlxEase.quartOut});
		add(vsOverhang);

		// Título "FREEPLAY" 48 px sobre una caja negra.
		vSliceTitle = new FlxText(8, 8, 0, 'FREEPLAY', 48);
		vSliceTitle.setFormat(vcr, 48, FlxColor.WHITE, LEFT);
		vSliceTitle.visible = false;

		vsTitleBg = new FlxSprite().makeGraphic(Math.round(vSliceTitle.width + 16), Math.round(vSliceTitle.height + 16), FlxColor.BLACK);
		vsTitleBg.x = vSliceTitle.x - 8;
		vsTitleBg.visible = false;
		add(vsTitleBg);
		add(vSliceTitle);

		// Pista de cambio de personaje: arriba al centro, gris y parpadeando.
		vSliceHint = new FlxText(-40, 18, FlxG.width - 16, '', 32);
		vSliceHint.setFormat(vcr, 32, 0xFF5F5F5F, CENTER);
		#if mobile
		vSliceHint.text = 'Tap the DJ to change characters';
		#else
		vSliceHint.text = 'Press [ TAB ] to change characters';
		#end
		vSliceHint.visible = true;
		vSliceHint.y -= 100;
		FlxTween.tween(vSliceHint, {y: vSliceHint.y + 100}, 0.8, {ease: FlxEase.quartOut});
		add(vSliceHint);

		// Sprite "highscore" que se anima cada cierto tiempo.
		var hsFrames:FlxAtlasFrames = vsTryAtlas('freeplay/highscore');
		if (hsFrames != null)
		{
			vsHighscoreSpr = new FlxSprite(FlxG.width - 420, 70);
			vsHighscoreSpr.frames = hsFrames;
			vsHighscoreSpr.animation.addByPrefix('highscore', 'highscore small instance 1', 24, false);
			vsHighscoreSpr.antialiasing = ClientPrefs.data.antialiasing;
			vsHighscoreSpr.visible = false;
			add(vsHighscoreSpr);
			vsHudObjs.push(vsHighscoreSpr);

			new FlxTimer().start(FlxG.random.float(12, 50), function(tmr:FlxTimer)
			{
				if (vsHighscoreSpr != null && vsHighscoreSpr.visible)
					vsHighscoreSpr.animation.play('highscore');
				tmr.time = FlxG.random.float(20, 60);
			}, 0);
		}

		// Puntaje de 7 dígitos con el atlas digital_numbers (45 px por dígito).
		var numFrames:FlxAtlasFrames = vsTryAtlas(activeStyle != null ? activeStyle.numbersAsset : 'digital_numbers');
		if (numFrames != null)
		{
			for (i in 0...7)
			{
				var n:FlxSprite = new FlxSprite(FlxG.width - 353 + (45 * i), 60);
				n.frames = numFrames;
				for (d in 0...10)
					n.animation.addByPrefix(VS_DIGITS[d], VS_DIGITS[d] + ' DIGITAL', 24, false);
				n.animation.play('ZERO', true);
				n.setGraphicSize(Std.int(n.width * 0.4));
				n.updateHitbox();
				n.antialiasing = ClientPrefs.data.antialiasing;
				n.visible = false;
				add(n);
				vsScoreNums.push(n);
				vsHudObjs.push(n);
			}
		}

		// Si falta el atlas de números, se usa el texto de siempre en la misma posición.
		scoreText.setFormat(vcr, 48, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreText.setPosition(FlxG.width - 353, 60);
		scoreText.visible = false;

		// Caja de "clear" + porcentaje.
		if (vsHasImage('freeplay/clearBox'))
		{
			vsClearBox = new FlxSprite(FlxG.width - 115, 65).loadGraphic(Paths.image('freeplay/clearBox'));
			vsClearBox.antialiasing = ClientPrefs.data.antialiasing;
			vsClearBox.visible = false;
			add(vsClearBox);
			vsHudObjs.push(vsClearBox);
		}

		vsCompletion = new FlxText(FlxG.width - 95, 82, 0, '0', 40);
		vsCompletion.setFormat(vcr, 40, FlxColor.WHITE, LEFT);
		vsCompletion.visible = false;
		add(vsCompletion);
		vsHudObjs.push(vsCompletion);

		// Texto de dificultad (solo si no existe el sprite freeplay/freeplay<dificultad>).
		diffText.setFormat(vcr, 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		diffText.setPosition((cutout * VS_DJ_POS_MULTI) + 90, 80);
		diffText.visible = false;

		// Flechas de dificultad.
		var selectorPath:String = activeStyle != null && activeStyle.selectorAsset.length > 0 ? activeStyle.selectorAsset : 'freeplay/freeplaySelector/freeplaySelector';
		var selFrames:FlxAtlasFrames = vsTryAtlas(selectorPath);
		if (selFrames == null) selFrames = vsTryAtlas('freeplay/freeplaySelector');
		if (selFrames != null)
		{
			vsDiffLeft = vsMakeSelector(selFrames, (cutout * VS_DJ_POS_MULTI) + 20, false);
			vsDiffRight = vsMakeSelector(selFrames, (cutout * VS_DJ_POS_MULTI) + 325, true);
		}
	}

	function vsMakeSelector(frames:FlxAtlasFrames, x:Float, flipped:Bool):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, 70);
		spr.frames = frames;
		spr.animation.addByPrefix('shine', 'arrow pointer loop', 24);
		spr.animation.play('shine');
		spr.flipX = flipped;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.visible = false;
		add(spr);
		vsHudObjs.push(spr);
		return spr;
	}

	function vsPressSelector(spr:FlxSprite):Void
	{
		if (spr == null || !vsIntroDone) return;

		spr.offset.y -= 5;
		spr.scale.set(0.5, 0.5);

		new FlxTimer().start(2 / 24, function(_)
		{
			spr.scale.set(1, 1);
			spr.updateHitbox();
		});
	}

	function vsTapHit(spr:FlxSprite, x:Float, y:Float):Bool
	{
		return spr != null
			&& x >= spr.x - 30 && x <= spr.x + spr.width + 30
			&& y >= spr.y - 30 && y <= spr.y + spr.height + 60;
	}

	function vsFinishIntro():Void
	{
		if (vsIntroDone || !vSliceEnabled) return;
		vsIntroDone = true;

		if (vSliceCard != null) vSliceCard.introDone();

		// Backing image: fade de negro a blanco.
		bg.visible = true;
		if (vsAngleMask != null) vsAngleMask.extraColor = FlxColor.BLACK;
		FlxTween.color(bg, 0.6, 0xFF000000, 0xFFFFFFFF, {
			ease: FlxEase.expoOut,
			onUpdate: function(_)
			{
				if (vsAngleMask != null) vsAngleMask.extraColor = bg.color;
			},
			onComplete: function(_)
			{
				if (vsBlackOverlay != null) vsBlackOverlay.visible = false;
			}
		});

		// La dificultad entra deslizándose desde la izquierda.
		var diffX:Float = (vsCutout() * VS_DJ_POS_MULTI) + 90;
		if (vsDiffSprite != null)
		{
			vsDiffSprite.visible = true;
			vsDiffSprite.x = -300;
			FlxTween.tween(vsDiffSprite, {x: diffX}, 0.6, {ease: FlxEase.quartOut});
		}
		else
		{
			diffText.visible = true;
		}

		if (vsDiffLeft != null) vsDiffLeft.visible = true;
		if (vsDiffRight != null) vsDiffRight.visible = true;

		for (dot in vsDots)
		{
			dot.alpha = 0;
			FlxTween.tween(dot, {alpha: 1}, 0.5, {ease: FlxEase.quartOut});
		}

		// El resto del HUD aparece 1 frame (a 24 fps) después.
		new FlxTimer().start(1 / 24, function(_)
		{
			for (obj in vsHudObjs)
				if (obj != null && obj != vsDiffLeft && obj != vsDiffRight) obj.visible = true;

			vSliceTitle.visible = true;
			vsTitleBg.visible = true;

			if (vsScoreNums.length == 0) scoreText.visible = true;
		});
	}

	function vsExit():Void
	{
		vsExiting = true;
		persistentUpdate = false;

		FlxTween.globalManager.clear();
		FlxTimer.globalManager.clear();

		FlxG.sound.play(Paths.sound('cancelMenu'));

		// Mismos movimientos / velocidades que exitMovers de Shadow Slice.
		var up:Array<FlxSprite> = [vsOverhang, vSliceTitle, vsTitleBg, vSliceHint];
		for (o in up)
			if (o != null) FlxTween.tween(o, {y: -164}, 0.2, {ease: FlxEase.expoIn});

		var left:Array<FlxSprite> = [vsDiffSprite, diffText].concat(vsDots);
		for (o in left)
			if (o != null) FlxTween.tween(o, {x: -300}, 0.25, {ease: FlxEase.expoIn});

		for (o in [vsDiffLeft, vsDiffRight])
			if (o != null) FlxTween.tween(o, {x: -o.width * 2}, 0.26, {ease: FlxEase.expoIn});

		var right:Array<FlxSprite> = [vsHighscoreSpr, vsClearBox, scoreText].concat(vsScoreNums);
		for (o in right)
			if (o != null) FlxTween.tween(o, {x: FlxG.width}, 0.3, {ease: FlxEase.expoIn});

		if (vsCompletion != null)
			FlxTween.tween(vsCompletion, {x: FlxG.width * 1.05}, 0.315, {ease: FlxEase.expoIn});

		if (vSliceDJ != null)
			FlxTween.tween(vSliceDJ, {x: -vSliceDJ.width * 1.6}, 0.5, {ease: FlxEase.expoIn});

		FlxTween.tween(bg, {x: FlxG.width * 1.5}, 0.4, {ease: FlxEase.expoIn});
		if (vsBlackOverlay != null) FlxTween.tween(vsBlackOverlay, {x: FlxG.width * 1.5}, 0.4, {ease: FlxEase.expoIn});
		if (vSliceCard != null) vSliceCard.disappear();

		if (vSliceCapsules != null)
		{
			for (capsule in vSliceCapsules.members)
				if (capsule != null) FlxTween.tween(capsule, {x: FlxG.width + 100}, 0.35, {ease: FlxEase.expoIn});
		}

		#if mobile
		if (backButton != null) FlxTween.tween(backButton, {x: FlxG.width + 300}, 0.45, {ease: FlxEase.expoIn});
		#end

		new FlxTimer().start(0.5, function(_)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new MainMenuState());
		});
	}

	function vsBuildDifficultySprite(id:String):FlxSprite
	{
		// Igual que DifficultySprite: se van quitando sufijos ("-pico") hasta encontrar el asset.
		var assetId:String = id;
		while (!vsHasImage('freeplay/freeplay' + assetId))
		{
			var parts:Array<String> = assetId.split('-');
			parts.pop();
			if (parts.length == 0) return null;
			assetId = parts.join('-');
		}

		var spr:FlxSprite = new FlxSprite();
		var atlas:FlxAtlasFrames = vsTryAtlas('freeplay/freeplay' + assetId);

		if (atlas != null)
		{
			spr.frames = atlas;
			spr.animation.addByPrefix('idle', 'idle0', 24, true);
			if (ClientPrefs.data.flashing) spr.animation.play('idle');
		}
		else
		{
			spr.loadGraphic(Paths.image('freeplay/freeplay' + assetId));
		}

		return spr;
	}

	function updateVSliceDifficulty(change:Int):Void
	{
		if (selectedDifficulties == null || selectedDifficulties.length == 0) return;

		var key:String = getSelectedDifficulty().name.toLowerCase();
		if (key == vsDiffKey) return;

		var cutout:Float = vsCutout();
		var targetX:Float = (cutout * VS_DJ_POS_MULTI) + 90;
		var previous:FlxSprite = vsDiffSprite;

		vsDiffKey = key;
		vsDiffSprite = vsBuildDifficultySprite(key);

		if (previous != null)
		{
			if (change != 0 && vsIntroDone)
			{
				FlxTween.tween(previous, {x: (change > 0 ? -320 : 500) + (cutout * VS_DJ_POS_MULTI)}, 0.2, {
					ease: FlxEase.circInOut,
					onComplete: function(_)
					{
						remove(previous, true);
						previous.destroy();
					}
				});
			}
			else
			{
				remove(previous, true);
				previous.destroy();
			}
		}

		// Sin sprite de dificultad se usa el texto.
		diffText.visible = vsIntroDone && vsDiffSprite == null;
		if (vsDiffSprite == null) return;

		var sprite:FlxSprite = vsDiffSprite;
		sprite.antialiasing = ClientPrefs.data.antialiasing;
		sprite.y = 80;
		sprite.x = targetX;
		sprite.visible = vsIntroDone;
		var backIdx:Int = vsBlackOverlay != null ? members.indexOf(vsBlackOverlay) : -1;
		if (backIdx >= 0) insert(backIdx, sprite);
		else vsAddBelowCapsules(sprite);

		if (change != 0 && vsIntroDone)
		{
			sprite.x = (change > 0 ? 500 : -320) + (cutout * VS_DJ_POS_MULTI);
			FlxTween.tween(sprite, {x: targetX}, 0.2, {ease: FlxEase.circInOut});
			sprite.alpha = 0.5;
			new FlxTimer().start(1 / 24, function(_) sprite.alpha = 1);
		}
	}

	function refreshVSliceDots():Void
	{
		if (vsDotsAsset == null) vsDotsAsset = vsHasImage('freeplay/seperator');
		if (selectedDifficulties == null || !vsDotsAsset) return;

		var prevIndex:Int = vsDotIndex;
		vsDotIndex = curDifficulty;

		var key:String = '';
		for (d in selectedDifficulties) key += d.name + '|';

		var rebuilt:Bool = key != vsDotsKey;
		if (rebuilt)
		{
			for (dot in vsDots)
			{
				remove(dot, true);
				dot.destroy();
			}

			vsDots = [];
			vsDotsKey = key;

			for (i in 0...selectedDifficulties.length)
			{
				var dot:FlxSprite = new FlxSprite().loadGraphic(Paths.image('freeplay/seperator'));
				dot.antialiasing = ClientPrefs.data.antialiasing;
				dot.alpha = vsIntroDone ? 1 : 0;
				vsDots.push(dot);
				add(dot);
			}
		}

		// Posiciones de refreshDots() en Shadow Slice (amount = 5, 30 px entre puntos).
		var count:Int = vsDots.length;
		var distance:Float = 30;
		var groupX:Float = 260 - (14.7 * ((count > 8 ? 8 : count) - 1));
		var shiftAmt:Float = (distance * 5) / 2;
		var curDot:Int = 0;
		var curRow:Int = 0;

		for (i in 0...count)
		{
			var dot:FlxSprite = vsDots[i];

			dot.x = (vsCutout() * VS_DJ_POS_MULTI) + ((groupX + (distance * curDot)) - shiftAmt);
			dot.y = 170 + (distance * curRow);

			curDot++;
			if (curDot >= 8)
			{
				curDot = 0;
				curRow++;
			}

			var diffName:String = selectedDifficulties[i].name.toLowerCase();
			var erect:Bool = diffName == 'erect' || diffName == 'nightmare';
			var selectedColor:Int = erect ? 0xFFC28AFF : 0xFFFAFAFA;
			var idleColor:Int = erect ? 0xFF34296A : 0xFF484848;

			FlxTween.cancelTweensOf(dot, ['color']);

			if (i == curDifficulty)
				dot.color = selectedColor;
			else if (!rebuilt && i == prevIndex)
				FlxTween.color(dot, 0.5, selectedColor, idleColor, {ease: FlxEase.quartOut});
			else
				dot.color = idleColor;
		}
	}

	function updateVSliceScore():Void
	{
		if (vsScoreNums.length > 0)
			setVSliceScore(Std.int(lerpScore));
		else
			scoreText.text = StringTools.lpad(Std.string(Std.int(lerpScore)), '0', 7);

		if (vsCompletion != null)
		{
			var pct:Int = Std.int(Math.max(0, Math.min(100, Math.floor(lerpRating * 100))));
			vsCompletion.text = Std.string(pct);

			// Mismo alineado a la derecha que txtCompletion.
			var shift:Float = pct >= 100 ? 10 : (pct < 10 ? -24 : 0);
			vsCompletion.x = FlxG.width - 95 - shift;
		}
	}

	function setVSliceScore(value:Int):Void
	{
		if (value == vsScoreShown) return;
		vsScoreShown = value;

		var v:Int = Std.int(Math.min(Math.max(value, 0), 9999999));

		for (i in 0...vsScoreNums.length)
		{
			var digit:Int = Std.int(v / Math.pow(10, vsScoreNums.length - 1 - i)) % 10;
			var n:FlxSprite = vsScoreNums[i];

			n.animation.play(VS_DIGITS[digit], true, false, 0);
			n.updateHitbox();

			if (digit == 1)
				n.offset.x -= 15;
			else if (digit != 4 && digit != 5 && digit != 7 && digit != 9)
				n.centerOffsets(false);
		}
	}

	// -------------------------------------------------------------------------
	// DIFICULTADES PERSONALIZADAS
	// -------------------------------------------------------------------------

	function chartExists(folder:String, chart:String):Bool
	{
		if (folder == null || folder.length == 0 || chart == null || chart.length == 0)
			return false;

		var path:String = Paths.getPath('data/$folder/$chart.json', TEXT);

		#if sys
		if (FileSystem.exists(path))
			return true;
		#end

		return Assets.exists(path);
	}

	function findVariant(
		displayName:String,
		charts:Array<String>,
		folders:Array<String>,
		baseDifficulty:Int
	):FreeplayDifficulty
	{
		for (folder in folders)
		{
			for (chart in charts)
			{
				if (chartExists(folder, chart))
				{
					return new FreeplayDifficulty(
						displayName,
						chart,
						folder,
						baseDifficulty,
						true,
						displayName
					);
				}
			}
		}

		return null;
	}

	function buildSongDifficulties():Void
	{
		selectedDifficulties = [];

		var songLowercase:String =
			Paths.formatToSongPath(songs[curSelected].songName);

		var defaultDifficulty:Int =
			Difficulty.defaultList.indexOf(Difficulty.getDefault());

		if (defaultDifficulty < 0 || defaultDifficulty >= Difficulty.list.length)
			defaultDifficulty = 0;

		// Dificultades estándar de Psych Engine.
		for (i in 0...Difficulty.list.length)
		{
			var chart:String = Highscore.formatSong(songLowercase, i);

			selectedDifficulties.push(new FreeplayDifficulty(
				Difficulty.getString(i),
				chart,
				songLowercase,
				i,
				false,
				Difficulty.getString(i, false)
			));
		}

		if (songs[curSelected].meta.exists && !songs[curSelected].meta.allowErectVariants)
		{
			if (selectedDifficulties.length == 0)
				selectedDifficulties.push(new FreeplayDifficulty(Difficulty.getDefault(), songLowercase, songLowercase, defaultDifficulty, false));
			return;
		}

		var erectFolders:Array<String> = [
			songs[curSelected].songName + " erect",
			songLowercase + " erect",
			songLowercase + "-erect",
			songLowercase
		];

		var erect:FreeplayDifficulty = findVariant(
			"Erect",
			[
				songLowercase + "-erect-erect",
				songLowercase + "-erect"
			],
			erectFolders,
			defaultDifficulty
		);

		if (erect != null)
			selectedDifficulties.push(erect);

		var nightmare:FreeplayDifficulty = findVariant(
			"Nightmare",
			[
				songLowercase + "-erect-nightmare"
			],
			erectFolders,
			defaultDifficulty
		);

		if (nightmare != null)
			selectedDifficulties.push(nightmare);

		if (selectedDifficulties.length == 0)
		{
			selectedDifficulties.push(new FreeplayDifficulty(
				Difficulty.getDefault(),
				songLowercase,
				songLowercase,
				0,
				false
			));
		}
	}

	function getSelectedDifficulty():FreeplayDifficulty
	{
		if (selectedDifficulties == null || selectedDifficulties.length == 0)
		{
			var songLowercase:String =
				Paths.formatToSongPath(songs[curSelected].songName);

			return new FreeplayDifficulty(
				"Normal",
				songLowercase,
				songLowercase,
				0,
				false
			);
		}

		curDifficulty = FlxMath.wrap(
			curDifficulty,
			0,
			selectedDifficulties.length - 1
		);

		return selectedDifficulties[curDifficulty];
	}

	function loadSelectedChart():Void
	{
		var selected:FreeplayDifficulty = getSelectedDifficulty();

		Mods.currentModDirectory = songs[curSelected].folder;

		Song.loadFromJson(selected.chart, selected.folder);
	}

	function getScoreDifficulty():Int
	{
		var selected:FreeplayDifficulty = getSelectedDifficulty();

		if (selected.baseDifficulty < 0 || selected.baseDifficulty >= Difficulty.list.length)
			return 0;

		return selected.baseDifficulty;
	}

	function getPreviewChartKey():String
	{
		var selected:FreeplayDifficulty = getSelectedDifficulty();
		return selected.folder + "/" + selected.chart;
	}

	// Copia las dificultades actuales para que PauseSubState pueda usarlas.
	function syncPauseDifficulties():Void
	{
		pauseDifficultyNames = [];
		pauseDifficultyCharts = [];
		pauseDifficultyFolders = [];
		pauseDifficultyCustom = [];
		pauseDifficultyBase = [];

		for (difficulty in selectedDifficulties)
		{
			pauseDifficultyNames.push(difficulty.name);
			pauseDifficultyCharts.push(difficulty.chart);
			pauseDifficultyFolders.push(difficulty.folder);
			pauseDifficultyCustom.push(difficulty.custom);
			pauseDifficultyBase.push(difficulty.baseDifficulty);
		}

		pauseCurrentDifficulty = curDifficulty;
		pauseModDirectory = songs[curSelected].folder;
	}

	// -------------------------------------------------------------------------
	// CONTROLES TÁCTILES
	// -------------------------------------------------------------------------

	#if mobile
	var backButton:mobile.MobileButton;
	var previewButton:mobile.TouchButton;
	var changersButton:mobile.TouchButton;
	var resetButton:mobile.TouchButton;
	var dragAccum:Float = 0;

	function createTouchButtons()
	{
		backButton = mobile.MobileButton.back();
		add(backButton);

		var buttonY:Float = bottomBG.y - 56;

		resetButton = makeTouchButton(
			Language.getPhrase('freeplay_touch_reset', 'RESET'),
			'reset',
			backButton.x - 170,
			buttonY
		);

		changersButton = makeTouchButton(
			Language.getPhrase('freeplay_touch_changers', 'MODIFIERS'),
			'modifiers',
			resetButton.x - 170,
			buttonY
		);

		previewButton = makeTouchButton(
			Language.getPhrase('freeplay_touch_preview', 'LISTEN'),
			'listen',
			changersButton.x - 170,
			buttonY
		);
	}

	function makeTouchButton(
		label:String,
		image:String,
		x:Float,
		y:Float
	):mobile.TouchButton
	{
		var button:mobile.TouchButton = new mobile.TouchButton(x, y, label);
		button.useImage(Paths.image('mobile/freeplay/$image'));
		add(button);
		return button;
	}

	function updateTouch()
	{
		touchAccept = touchPreview = touchChangers = touchReset = false;

		mobile.TouchInput.blockGestures = !player.playingMusic;

		changersButton.visible = resetButton.visible = !player.playingMusic;

		if (previewButton.justTapped)
		{
			touchPreview = true;
			return;
		}

		if (player.playingMusic)
		{
			dragAccum = 0;
			return;
		}

		if (changersButton.justTapped)
		{
			touchChangers = true;
			return;
		}

		if (resetButton.justTapped)
		{
			touchReset = true;
			return;
		}

		if (
			mobile.TouchInput.justSwiped('ui_left')
			|| mobile.TouchInput.justSwiped('ui_right')
		)
		{
			changeDiff(mobile.TouchInput.justSwiped('ui_left') ? -1 : 1);
			_updateSongLastDifficulty();
		}

		if (songs.length > 1 && mobile.TouchInput.isDragging())
		{
			var step:Float = 100;
			dragAccum += mobile.TouchInput.dragDeltaY();

			while (dragAccum >= step)
			{
				dragAccum -= step;
				changeSelection(-1);
			}

			while (dragAccum <= -step)
			{
				dragAccum += step;
				changeSelection(1);
			}
		}
		else
		{
			dragAccum = 0;
		}

		if (!mobile.TouchInput.justTapped())
			return;

		var tapX:Float = mobile.TouchInput.tapX;
		var tapY:Float = mobile.TouchInput.tapY;

		if (vSliceEnabled && vsDiffLeft != null)
		{
			// Flechas de dificultad de Shadow Slice.
			if (vsTapHit(vsDiffLeft, tapX, tapY) || vsTapHit(vsDiffRight, tapX, tapY))
			{
				changeDiff(vsTapHit(vsDiffLeft, tapX, tapY) ? -1 : 1);
				_updateSongLastDifficulty();
				return;
			}
		}
		else if (tapX >= scoreText.x - 6 && tapY <= scoreBG.y + scoreBG.height)
		{
			changeDiff(tapX < diffText.x + diffText.width / 2 ? -1 : 1);
			_updateSongLastDifficulty();
			return;
		}

		for (i in _lastVisibles)
		{
			if (
				mobile.TouchInput.overlapsScreen(grpSongs.members[i], tapX, tapY, null, 10)
				|| mobile.TouchInput.overlapsScreen(iconArray[i], tapX, tapY)
			)
			{
				if (i == curSelected)
					touchAccept = true;
				else
					changeSelection(i - curSelected);

				break;
			}
		}
	}

	override function openSubState(subState:flixel.FlxSubState)
	{
		mobile.TouchInput.blockGestures = false;
		super.openSubState(subState);
	}
	#end

	var touchAccept:Bool = false;
	var touchPreview:Bool = false;
	var touchChangers:Bool = false;
	var touchReset:Bool = false;

	override function closeSubState()
	{
		changeSelection(0, false);
		persistentUpdate = true;
		super.closeSubState();
		if (vSliceCharSelectOpened)
		{
			vSliceCharSelectOpened = false;
			if (characterBeforeSelect != selectedCharacter)
			{
				// Rebuild once so the V-Slice song ownership filter, metadata,
				// scores and character-specific style all stay in sync.
				FlxTransitionableState.skipNextTransIn = true;
				new FlxTimer().start(0.01, function(_) MusicBeatState.switchState(new FreeplayState()));
				return;
			}
			vSliceBuiltCharacter = '';
			refreshVSliceCharacter();
		}
	}

	public function addSong(
		songName:String,
		weekNum:Int,
		songCharacter:String,
		color:Int
	)
	{
		songs.push(new SongMetadata(songName, weekNum, songCharacter, color));
	}

	function weekIsLocked(name:String):Bool
	{
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);

		return (
			!leWeek.startUnlocked
			&& leWeek.weekBefore.length > 0
			&& (
				!StoryMenuState.weekCompleted.exists(leWeek.weekBefore)
				|| !StoryMenuState.weekCompleted.get(leWeek.weekBefore)
			)
		);
	}

	override function update(elapsed:Float)
	{
		if (WeekData.weeksList.length < 1)
			return;

		if (vsExiting)
		{
			updateTexts(elapsed);
			super.update(elapsed);
			return;
		}

		#if mobile
		var tappedDJ:Bool = (vSliceDJ != null && mobile.TouchInput.tappedOn(vSliceDJ, null, 20))
			|| (oldCharButton != null && mobile.TouchInput.tappedOn(oldCharButton, null, 20));
		#else
		var tappedDJ:Bool = false;
		#end
		if (!player.playingMusic && subState == null && (FlxG.keys.justPressed.TAB || tappedDJ))
		{
			openVSliceCharacterSelect();
		}

		if (vSliceCard != null && subState == null) updateVSliceCapsules(elapsed);

		if (vSliceEnabled && vSliceHint != null)
		{
			vsHintTimer += elapsed * 2;
			vSliceHint.alpha = FlxMath.lerp(0.3, 0.9, (Math.sin(vsHintTimer) + 1) / 2);
		}

		if (FlxG.sound.music.volume < 0.7)
			FlxG.sound.music.volume += 0.5 * elapsed;

		// V-Slice previews use a metadata-defined time window rather than
		// always playing the instrumental from its first sample to the end.
		if (player != null && player.playingMusic && FlxG.sound.music != null
			&& curSelected >= 0 && curSelected < songs.length && songs[curSelected].meta.exists)
		{
			var previewStart:Float = Math.max(0, songs[curSelected].meta.freeplayPrevStart * 1000);
			var previewEnd:Float = songs[curSelected].meta.freeplayPrevEnd * 1000;
			if (previewEnd > previewStart && FlxG.sound.music.time >= previewEnd)
			{
				FlxG.sound.music.time = previewStart;
				player.curTime = previewStart;
				if (vocals != null && vocals.length > previewStart) vocals.time = previewStart;
				if (opponentVocals != null && opponentVocals.length > previewStart) opponentVocals.time = previewStart;
			}
		}

		lerpScore = Math.floor(
			FlxMath.lerp(intendedScore, lerpScore, Math.exp(-elapsed * 24))
		);
		lerpRating = FlxMath.lerp(
			intendedRating,
			lerpRating,
			Math.exp(-elapsed * 12)
		);

		if (Math.abs(lerpScore - intendedScore) <= 10)
			lerpScore = intendedScore;

		#if mobile
		if (subState == null)
			updateTouch();
		#end

		if (Math.abs(lerpRating - intendedRating) <= 0.01)
			lerpRating = intendedRating;

		var ratingSplit:Array<String> = Std.string(
			CoolUtil.floorDecimal(lerpRating * 100, 2)
		).split('.');

		if (ratingSplit.length < 2)
			ratingSplit.push('');

		while (ratingSplit[1].length < 2)
			ratingSplit[1] += '0';

		var shiftMult:Int = 1;

		if (FlxG.keys.pressed.SHIFT)
			shiftMult = 3;

		if (!player.playingMusic)
		{
			if (vSliceEnabled)
			{
				updateVSliceScore();
			}
			else
			{
				scoreText.text = Language.getPhrase(
					'personal_best',
					'PERSONAL BEST: {1} ({2}%)',
					[lerpScore, ratingSplit.join('.')]
				);

				positionHighscore();
			}

			if (songs.length > 1)
			{
				if (FlxG.keys.justPressed.HOME)
				{
					curSelected = 0;
					changeSelection(0);
					holdTime = 0;
				}
				else if (FlxG.keys.justPressed.END)
				{
					curSelected = songs.length - 1;
					changeSelection(0);
					holdTime = 0;
				}

				if (vSliceEnabled)
				{
					// Teclas mantenidas: mismos tiempos que Shadow Slice (0.9 s y luego cada 0.07 s).
					var upHeld:Bool = controls.UI_UP;
					var downHeld:Bool = controls.UI_DOWN;

					if (upHeld || downHeld)
					{
						var dir:Int = upHeld ? -1 : 1;

						if (vsSpamming)
						{
							if (vsSpamTimer >= 0.07)
							{
								vsSpamTimer = 0;
								changeSelection(dir);
							}
						}
						else if (vsSpamTimer >= 0.9)
						{
							vsSpamming = true;
						}
						else if (vsSpamTimer <= 0)
						{
							changeSelection(dir);
						}

						vsSpamTimer += elapsed;
					}
					else
					{
						vsSpamming = false;
						vsSpamTimer = 0;
					}
				}
				else
				{
					if (controls.UI_UP_P)
					{
						changeSelection(-shiftMult);
						holdTime = 0;
					}

					if (controls.UI_DOWN_P)
					{
						changeSelection(shiftMult);
						holdTime = 0;
					}

					if (controls.UI_DOWN || controls.UI_UP)
					{
						var checkLastHold:Int = Math.floor((holdTime - 0.5) * 10);
						holdTime += elapsed;
						var checkNewHold:Int = Math.floor((holdTime - 0.5) * 10);

						if (holdTime > 0.5 && checkNewHold - checkLastHold > 0)
						{
							changeSelection(
								(checkNewHold - checkLastHold)
								* (controls.UI_UP ? -shiftMult : shiftMult)
							);
						}
					}
				}

				if (FlxG.mouse.wheel != 0)
				{
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.2);
					changeSelection(-shiftMult * FlxG.mouse.wheel, false);
				}
			}

			if (controls.UI_LEFT_P)
			{
				changeDiff(-1);
				_updateSongLastDifficulty();
			}
			else if (controls.UI_RIGHT_P)
			{
				changeDiff(1);
				_updateSongLastDifficulty();
			}
		}

		if (controls.BACK)
		{
			if (player.playingMusic)
			{
				FlxG.sound.music.stop();
				destroyFreeplayVocals();
				FlxG.sound.music.volume = 0;
				instPlaying = -1;
				instPlayingChart = null;

				player.playingMusic = false;
				player.switchPlayMusic();

				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
				FlxTween.tween(FlxG.sound.music, {volume: 1}, 1);
			}
			else if (vSliceEnabled && vsIntroDone)
			{
				vsExit();
			}
			else
			{
				persistentUpdate = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new MainMenuState());
			}
		}

		if (
			(FlxG.keys.justPressed.CONTROL || touchChangers)
			&& !player.playingMusic
		)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if (FlxG.keys.justPressed.SPACE || touchPreview)
		{
			var previewKey:String = getPreviewChartKey();

			if (instPlayingChart != previewKey && !player.playingMusic)
			{
				destroyFreeplayVocals();
				FlxG.sound.music.volume = 0;

				Mods.currentModDirectory = songs[curSelected].folder;

				try
				{
					loadSelectedChart();

					if (PlayState.SONG.needsVoices)
					{
						vocals = new FlxSound();

						try
						{
							var playerVocals:String =
								getVocalFromCharacter(PlayState.SONG.player1);

							var loadedVocals = Paths.voices(
								PlayState.SONG.song,
								(playerVocals != null && playerVocals.length > 0)
									? playerVocals
									: 'Player'
							);

							if (loadedVocals == null)
								loadedVocals = Paths.voices(PlayState.SONG.song);

							if (loadedVocals != null && loadedVocals.length > 0)
							{
								vocals.loadEmbedded(loadedVocals);
								FlxG.sound.list.add(vocals);
								vocals.persist = vocals.looped = true;
								vocals.volume = 0.8;
								vocals.play();
								vocals.pause();
							}
							else
							{
								vocals = FlxDestroyUtil.destroy(vocals);
							}
						}
						catch (e:Dynamic)
						{
							vocals = FlxDestroyUtil.destroy(vocals);
						}

						opponentVocals = new FlxSound();

						try
						{
							var oppVocals:String =
								getVocalFromCharacter(PlayState.SONG.player2);

							var loadedVocals = Paths.voices(
								PlayState.SONG.song,
								(oppVocals != null && oppVocals.length > 0)
									? oppVocals
									: 'Opponent'
							);

							if (loadedVocals != null && loadedVocals.length > 0)
							{
								opponentVocals.loadEmbedded(loadedVocals);
								FlxG.sound.list.add(opponentVocals);
								opponentVocals.persist = opponentVocals.looped = true;
								opponentVocals.volume = 0.8;
								opponentVocals.play();
								opponentVocals.pause();
							}
							else
							{
								opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
							}
						}
						catch (e:Dynamic)
						{
							opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
						}
					}

					FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0.8);
					FlxG.sound.music.pause();

					instPlaying = curSelected;
					instPlayingChart = previewKey;

					player.playingMusic = true;
					player.curTime = Math.max(0, songs[curSelected].meta.freeplayPrevStart * 1000);
					FlxG.sound.music.time = player.curTime;
					if (vocals != null && vocals.length > player.curTime) vocals.time = player.curTime;
					if (opponentVocals != null && opponentVocals.length > player.curTime) opponentVocals.time = player.curTime;
					player.switchPlayMusic();
					player.pauseOrResume(true);
				}
				catch (e:Dynamic)
				{
					destroyFreeplayVocals();

					missingText.text =
						'ERROR WHILE LOADING PREVIEW:\n' + Std.string(e);
					missingText.screenCenter(Y);
					missingText.visible = true;
					missingTextBG.visible = true;

					FlxG.sound.play(Paths.sound('cancelMenu'));
				}
			}
			else if (instPlayingChart == previewKey && player.playingMusic)
			{
				player.pauseOrResume(!player.playing);
			}
		}
		else if ((controls.ACCEPT || touchAccept) && !player.playingMusic)
		{
			if (vSliceCard != null) vSliceCard.confirm();
			if (vSliceDJ != null) playVSliceDJAnimation('confirm', 'Confirm');
			persistentUpdate = false;

			try
			{
				Mods.currentModDirectory = songs[curSelected].folder;

				loadSelectedChart();

				PlayState.isStoryMode = false;
				PlayState.storyDifficulty = getScoreDifficulty();

				// Guarda el chart elegido para el menú de pausa.
				var selected:FreeplayDifficulty = getSelectedDifficulty();

				currentCustomDifficulty = selected.custom ? selected.saveName : null;
				currentCustomChart = selected.custom ? selected.chart : null;
				currentCustomFolder = selected.custom ? selected.folder : null;
				currentFreeplaySong = songs[curSelected].songName;

				// El menú de pausa recibirá también todas las dificultades disponibles.
				syncPauseDifficulties();

				trace('CURRENT WEEK: ' + WeekData.getWeekFileName());
			}
			catch (e:Dynamic)
			{
				trace('ERROR! ${Std.string(e)}');

				var errorStr:String = Std.string(e);

				if (errorStr.contains('There is no TEXT asset with an ID of'))
				{
					var songLowercase:String =
						Paths.formatToSongPath(songs[curSelected].songName);

					var startIndex:Int = errorStr.indexOf(songLowercase);

					if (startIndex >= 0)
						errorStr = 'Missing file: ' + errorStr.substring(startIndex);
				}

				missingText.text = 'ERROR WHILE LOADING CHART:\n$errorStr';
				missingText.screenCenter(Y);
				missingText.visible = true;
				missingTextBG.visible = true;

				FlxG.sound.play(Paths.sound('cancelMenu'));

				persistentUpdate = true;
				updateTexts(elapsed);
				super.update(elapsed);
				return;
			}

			@:privateAccess
			if (PlayState._lastLoadedModDirectory != Mods.currentModDirectory)
			{
				trace('CHANGED MOD DIRECTORY, RELOADING STUFF');
				Paths.freeGraphicsFromMemory();
			}

			// V-Slice applies the active FreeplayStyle's startDelay after the
			// DJ/capsule confirmation. Keep that timing per player/style instead
			// of forcing every profile through the same generic transition.
			var transitionDelay:Float = vSliceEnabled && activeStyle != null
				? Math.max(0, activeStyle.startDelay)
				: 0;
			var beginSongTransition = function():Void
			{
				LoadingState.prepareToSong();
				LoadingState.loadAndSwitchState(new PlayState());

				#if !SHOW_LOADING_SCREEN
				FlxG.sound.music.stop();
				#end

				stopMusicPlay = true;
				destroyFreeplayVocals();

				#if (MODS_ALLOWED && DISCORD_ALLOWED)
				DiscordClient.loadModRPC();
				#end
			};
			if (transitionDelay > 0)
				new FlxTimer().start(transitionDelay, function(_) beginSongTransition());
			else
				beginSongTransition();
		}
		else if ((controls.RESET || touchReset) && !player.playingMusic)
		{
			persistentUpdate = false;

			openSubState(new ResetScoreSubState(
				songs[curSelected].songName,
				getScoreDifficulty(),
				songs[curSelected].songCharacter
			));

			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		updateTexts(elapsed);
		super.update(elapsed);
	}

	function getVocalFromCharacter(char:String)
	{
		try
		{
			var path:String = Paths.getPath('characters/$char.json', TEXT);

			#if MODS_ALLOWED
			var character:Dynamic = Json.parse(File.getContent(path));
			#else
			var character:Dynamic = Json.parse(Assets.getText(path));
			#end

			return character.vocals_file;
		}
		catch (e:Dynamic) {}

		return null;
	}

	public static function destroyFreeplayVocals()
	{
		if (vocals != null)
			vocals.stop();

		vocals = FlxDestroyUtil.destroy(vocals);

		if (opponentVocals != null)
			opponentVocals.stop();

		opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
	}

	// -------------------------------------------------------------------------
	// CAMBIO DE DIFICULTAD
	// -------------------------------------------------------------------------

	function changeDiff(change:Int = 0)
	{
		if (
			player.playingMusic
			|| selectedDifficulties == null
			|| selectedDifficulties.length == 0
		)
			return;

		curDifficulty = FlxMath.wrap(
			curDifficulty + change,
			0,
			selectedDifficulties.length - 1
		);

		var selected:FreeplayDifficulty = getSelectedDifficulty();
		var scoreDiff:Int = getScoreDifficulty();

		// Mantiene actualizada la lista de dificultades del pause.
		syncPauseDifficulties();

		#if !switch
		if (selected.custom)
		{
			intendedScore = Highscore.getCustomScore(
				songs[curSelected].songName,
				selected.saveName
			);

			intendedRating = Highscore.getCustomRating(
				songs[curSelected].songName,
				selected.saveName
			);
		}
		else
		{
			intendedScore = Highscore.getScore(
				songs[curSelected].songName,
				scoreDiff
			);

			intendedRating = Highscore.getRating(
				songs[curSelected].songName,
				scoreDiff
			);
		}
		#end

		lastDifficultyName = selected.name;

		var displayDiff:String = selected.name;

		if (selectedDifficulties.length > 1)
			diffText.text = '< ' + displayDiff.toUpperCase() + ' >';
		else
			diffText.text = displayDiff.toUpperCase();

		positionHighscore();

		if (vSliceEnabled)
		{
			if (change != 0) vsPressSelector(change < 0 ? vsDiffLeft : vsDiffRight);
			updateVSliceDifficulty(change);
			refreshVSliceDots();
		}

		missingText.visible = false;
		missingTextBG.visible = false;
	}

	function changeSelection(change:Int = 0, playSound:Bool = true)
	{
		if (player.playingMusic || songs.length == 0)
			return;

		curSelected = FlxMath.wrap(curSelected + change, 0, songs.length - 1);

		if (playSound)
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

		var newColor:Int = vSliceEnabled ? FlxColor.WHITE : songs[curSelected].color;

		if (newColor != intendedColor)
		{
			intendedColor = newColor;
			FlxTween.cancelTweensOf(bg);
			FlxTween.color(bg, 1, bg.color, intendedColor);
		}

		for (num => item in grpSongs.members)
		{
			var icon:HealthIcon = iconArray[num];

			item.alpha = 0.6;
			icon.alpha = 0.6;

			if (item.targetY == curSelected)
			{
				item.alpha = 1;
				icon.alpha = 1;
			}
		}

		Mods.currentModDirectory = songs[curSelected].folder;
		PlayState.storyWeek = songs[curSelected].week;

		Difficulty.loadFromWeek();

		buildSongDifficulties();

		var savedDiff:String = songs[curSelected].lastDifficulty;
		var foundDifficulty:Bool = false;

		if (savedDiff != null)
		{
			for (i in 0...selectedDifficulties.length)
			{
				if (
					selectedDifficulties[i].name == savedDiff
					|| selectedDifficulties[i].saveName == savedDiff
				)
				{
					curDifficulty = i;
					foundDifficulty = true;
					break;
				}
			}
		}

		if (!foundDifficulty && lastDifficultyName != null)
		{
			for (i in 0...selectedDifficulties.length)
			{
				if (
					selectedDifficulties[i].name == lastDifficultyName
					|| selectedDifficulties[i].saveName == lastDifficultyName
				)
				{
					curDifficulty = i;
					foundDifficulty = true;
					break;
				}
			}
		}

		if (!foundDifficulty)
		{
			curDifficulty = 0;

			for (i in 0...selectedDifficulties.length)
			{
				if (
					selectedDifficulties[i].saveName == Difficulty.getDefault()
					|| selectedDifficulties[i].name == Difficulty.getDefault()
				)
				{
					curDifficulty = i;
					break;
				}
			}
		}

		changeDiff(0);
		_updateSongLastDifficulty();
		if (vSliceEnabled) updateVSliceAlbum();
	}

	inline private function _updateSongLastDifficulty()
	{
		if (selectedDifficulties != null && selectedDifficulties.length > 0)
		{
			var selected:FreeplayDifficulty = getSelectedDifficulty();

			songs[curSelected].lastDifficulty = selected.saveName;
			lastDifficultyName = selected.name;

			syncPauseDifficulties();
		}
	}

	private function positionHighscore()
	{
		// En V-Slice el HUD se posiciona en createVSliceHUD().
		if (vSliceEnabled) return;

		scoreText.x = FlxG.width - scoreText.width - 6;
		scoreBG.scale.x = FlxG.width - scoreText.x + 6;
		scoreBG.x = FlxG.width - (scoreBG.scale.x / 2);
		diffText.x = Std.int(scoreBG.x + (scoreBG.width / 2));
		diffText.x -= diffText.width / 2;
	}

	var _drawDistance:Int = 4;
	var _lastVisibles:Array<Int> = [];

	function isPSSongNew(song:SongMetadata):Bool
	{
		if (song == null || !song.meta.exists || !song.meta.allowNewTag) return false;
		var baseId:String = Paths.formatToSongPath(song.songName);
		for (savedSong in Highscore.songScores.keys())
			if (savedSong != null && savedSong.startsWith(baseId) && Highscore.songScores.get(savedSong) > 0)
				return false;
		return true;
	}

	public function updateTexts(elapsed:Float = 0.0)
	{
		lerpSelected = FlxMath.lerp(
			curSelected,
			lerpSelected,
			Math.exp(-elapsed * 9.6)
		);

		for (i in _lastVisibles)
		{
			grpSongs.members[i].visible = grpSongs.members[i].active = false;
			iconArray[i].visible = iconArray[i].active = false;
			if (i < vsWeekTexts.length) vsWeekTexts[i].visible = false;
			if (i < vsRatingTexts.length) vsRatingTexts[i].visible = false;
			if (i < vsNewTags.length) vsNewTags[i].visible = false;
			if (i < vsPixelIcons.length && vsPixelIcons[i] != null) vsPixelIcons[i].visible = false;
		}

		_lastVisibles = [];

		// En V-Slice se dibujan más cápsulas hacia abajo (la lista llega hasta el fondo de la pantalla).
		var drawBack:Int = vSliceEnabled ? 2 : _drawDistance;
		var drawFwd:Int = vSliceEnabled ? 7 : _drawDistance;

		var min:Int = Math.round(
			Math.max(0, Math.min(songs.length, lerpSelected - drawBack))
		);

		var max:Int = Math.round(
			Math.max(0, Math.min(songs.length, lerpSelected + drawFwd))
		);

		for (i in min...max)
		{
			var item:Alphabet = grpSongs.members[i];
			var icon:HealthIcon = iconArray[i];

			if (vSliceEnabled)
			{
				// El texto y el icono siguen a su cápsula (que ya se mueve con el suavizado de Shadow Slice).
				var capsule = vSliceCapsules != null && i < vSliceCapsules.members.length ? vSliceCapsules.members[i] : null;
				if (capsule == null || !capsule.visible) continue;

				item.visible = item.active = true;
				item.scale.set(0.55, 0.55);
				item.alpha = i == curSelected ? 1 : 0.6;
				if (activeStyle != null && activeStyle.capsuleTextColors.length > 0)
				{
					var colorIndex:Int = i == curSelected ? 0 : Std.int(Math.min(1, activeStyle.capsuleTextColors.length - 1));
					var parsedColor:Null<FlxColor> = FlxColor.fromString(activeStyle.capsuleTextColors[colorIndex]);
					if (parsedColor != null) item.color = parsedColor;
				}
				item.x = capsule.x + 104;
				item.y = capsule.y + (capsule.height * 0.5) - 17;

				if (i < vsWeekTexts.length)
				{
					var weekInfo = vsWeekTexts[i];
					weekInfo.x = capsule.x + 106;
					weekInfo.y = item.y + 24;
					weekInfo.alpha = item.alpha;
					weekInfo.visible = songs[i].meta.freeplayWeekName.length > 0;
				}
				if (i < vsRatingTexts.length)
				{
					var ratingInfo = vsRatingTexts[i];
					ratingInfo.x = capsule.x + capsule.width - 58;
					ratingInfo.y = item.y + 17;
					ratingInfo.alpha = item.alpha;
					ratingInfo.visible = songs[i].meta.songRating >= 0;
				}
				if (i < vsNewTags.length)
				{
					var newInfo = vsNewTags[i];
					newInfo.x = capsule.x + capsule.width - 116;
					newInfo.y = item.y - 22;
					newInfo.alpha = item.alpha;
					newInfo.visible = isPSSongNew(songs[i]);
				}

				var pixelIcon:FlxSprite = i < vsPixelIcons.length ? vsPixelIcons[i] : null;
				if (pixelIcon != null)
				{
					icon.visible = icon.active = false;
					pixelIcon.visible = true;
					pixelIcon.x = capsule.x + 34;
					pixelIcon.y = item.y - 4;
					pixelIcon.alpha = item.alpha;
				}
				else
				{
					icon.visible = icon.active = true;
					icon.setGraphicSize(48, 48);
					icon.updateHitbox();
					icon.x = capsule.x + 36;
					icon.y = item.y - 3;
				}

				_lastVisibles.push(i);
				continue;
			}

			item.visible = item.active = true;
			item.x = ((item.targetY - lerpSelected) * item.distancePerItem.x) + item.startPosition.x;
			item.y = ((item.targetY - lerpSelected) * 1.3 * item.distancePerItem.y) + item.startPosition.y;

			icon.visible = icon.active = true;

			_lastVisibles.push(i);
		}
	}

	override function beatHit():Void
	{
		super.beatHit();
		if (vSliceCard != null) vSliceCard.beatHit(curBeat);
	}

	override function destroy():Void
	{
		#if mobile
		mobile.TouchInput.blockGestures = false;
		#end

		super.destroy();

		FlxG.autoPause = ClientPrefs.data.autoPause;

		if (!FlxG.sound.music.playing && !stopMusicPlay)
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
	}
}

// -----------------------------------------------------------------------------
// DATOS DE DIFICULTAD PARA FREEPLAY
// -----------------------------------------------------------------------------

class FreeplayDifficulty
{
	public var name:String;
	public var chart:String;
	public var folder:String;
	public var baseDifficulty:Int;
	public var custom:Bool;
	public var saveName:String;

	public function new(
		name:String,
		chart:String,
		folder:String,
		baseDifficulty:Int,
		custom:Bool = false,
		saveName:String = null
	)
	{
		this.name = name;
		this.chart = chart;
		this.folder = folder;
		this.baseDifficulty = baseDifficulty;
		this.custom = custom;
		this.saveName = saveName == null ? name : saveName;
	}
}

class SongMetadata
{
	public var songName:String = "";
	public var week:Int = 0;
	public var songCharacter:String = "";
	public var color:Int = -7179779;
	public var folder:String = "";
	public var lastDifficulty:String = null;
	public var meta:VSliceFreeplayMeta;

	public function new(
		song:String,
		week:Int,
		songCharacter:String,
		color:Int
	)
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.color = color;
		this.folder = Mods.currentModDirectory;

		if (this.folder == null)
			this.folder = '';

		meta = VSliceFreeplayMeta.get(song);
	}
}
