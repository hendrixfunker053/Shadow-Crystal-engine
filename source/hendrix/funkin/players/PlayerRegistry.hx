package hendrix.funkin.players;

import hendrix.compatibility.ModsHelper;
import haxe.Json;
import hendrix.funkin.players.PlayerData;
import hendrix.compatibility.funkin.FunkinPath;





//TODO softcode this soon
class PlayerRegistry extends PsliceRegistry{
    public static var instance:PlayerRegistry = new PlayerRegistry();
    /** Ultimo error al cargar un personaje (para diagnosticar desde Freeplay). */
    public static var lastError:String = '';
    static final FALLBACK_BF:String = '{"version":"1.0.0","name":"Boyfriend","ownedChars":["bf","bf-car","bf-pixel","bf-christmas","bf-holding-gf"],"showUnownedChars":true,"unlocked":true,"freeplayStyle":"bf","freeplayDJ":{"assetPath":"freeplay/freeplay-boyfriend","cartoon":{"soundClickFrame":80,"soundCartoonFrame":85,"loopBlinkFrame":112,"loopFrame":166,"channelChangeFrame":60},"fistPump":{"introStartFrame":0,"introEndFrame":4,"loopStartFrame":4,"loopEndFrame":-1,"introBadStartFrame":0,"introBadEndFrame":4,"loopBadStartFrame":4,"loopBadEndFrame":-1},"charSelect":{"transitionDelay":0.45},"text1":"BOYFRIEND","text2":"HOT BLOODED IN MORE WAYS THAN ONE","text3":"PROTECT YO NUTS","animations":[{"name":"intro","prefix":"boyfriend dj intro","offsets":[631.7,362.6]},{"name":"idle","prefix":"Boyfriend DJ","offsets":[625,360]},{"name":"idleEasterEgg","prefix":"bf dj afk","offsets":[1274.5,418.5]},{"name":"confirm","prefix":"Boyfriend DJ confirm","offsets":[625,360]},{"name":"fistPump","prefix":"Boyfriend DJ fist pump","offsets":[625,360]},{"name":"cartoon","prefix":"Boyfriend DJ watchin tv OG","offsets":[625,360]},{"name":"loss","prefix":"Boyfriend DJ loss reaction 1","offsets":[625,360]},{"name":"charSelect","prefix":"Boyfriend DJ to CS","offsets":[625,360]},{"name":"newUnlock","prefix":"Boyfriend DJ new character ","offsets":[625,360]}]},"charSelect":{"position":4,"gf":{"assetPath":"charSelect/gfChill","animInfoPath":"charSelect/gfAnimInfo","visualizer":false}},"results":{"music":{"PERFECT_GOLD":"resultsPERFECT","PERFECT":"resultsPERFECT","EXCELLENT":"resultsEXCELLENT","GREAT":"resultsNORMAL","GOOD":"resultsNORMAL","SHIT":"resultsSHIT"},"perfectGold":[{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/bed","zIndex":500,"offsets":[1342,370],"loopFrameLabel":"LOOP START"},{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/hearts","zIndex":501,"delay":4.41,"offsets":[1342,370],"loopFrame":43},{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/bed","startFrameLabel":"INTRO 2","filter":"safe","zIndex":500,"offsets":[1342,370],"loopFrameLabel":"LOOP 2"},{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/tickleFight","filter":"safe","zIndex":501,"delay":4.41,"offsets":[2387,1146],"scale":0.6,"sound":"shared:tickleFight","loopFrameLabel":"LOOP"}],"perfect":[{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/bed","startFrameLabel":"INTRO","filter":"naughty","zIndex":500,"offsets":[1342,370],"loopFrameLabel":"LOOP START"},{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/hearts","filter":"naughty","zIndex":501,"delay":4.41,"offsets":[1342,370],"loopFrame":43},{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/bed","startFrameLabel":"INTRO 2","filter":"safe","zIndex":500,"offsets":[1342,370],"loopFrameLabel":"LOOP 2"},{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsPERFECT/tickleFight","filter":"safe","zIndex":501,"delay":4.41,"offsets":[2387,1146],"scale":0.6,"sound":"shared:tickleFight","loopFrameLabel":"LOOP"}],"excellent":[{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsEXCELLENT","zIndex":500,"offsets":[1329,429],"loopFrame":29}],"great":[{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsGREAT/gf","scale":0.93,"delay":0.25,"offsets":[802,331],"zIndex":499,"loopFrame":9},{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsGREAT/bf","scale":0.93,"zIndex":500,"offsets":[929,363],"loopFrame":15}],"good":[{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsGOOD/bf","zIndex":501,"offsets":[662,371],"loopFrame":14},{"renderType":"sparrow","assetPath":"shared:resultScreen/results-bf/resultsGOOD/resultGirlfriendGOOD","zIndex":500,"delay":0.91,"offsets":[629,323],"loopFrame":9}],"loss":[{"renderType":"animateatlas","assetPath":"shared:resultScreen/results-bf/resultsSHIT","zIndex":500,"offsets":[0,20],"loopFrameLabel":"Loop Start"}]}}';
    public function new() {
        super('players');
    }

    public function isCharacterOwned(id:String):Bool {
        return true;
    }
    public function hasNewCharacter():Bool {
        return false;
    }
    public function fetchEntry(playableCharId:String):Null<PlayableCharacter> {
        try {
            var player_blob:Dynamic = readJson(playableCharId);// new PlayerData();
            // Si el JSON no se encuentra (assets sin copiar / ruta distinta) usamos el de BF embebido
            // para que Freeplay nunca reciba un personaje null.
            if(player_blob == null && playableCharId == 'bf') player_blob = Json.parse(FALLBACK_BF);
            if(player_blob == null) { lastError = '$playableCharId: registry/players/$playableCharId.json not found'; return null; }
            var player_data = new PlayerData().mergeWithJson(player_blob,["freeplayDJ"]);
            var dj = new PlayerFreeplayDJData().mergeWithJson(player_blob.freeplayDJ);
            player_data.freeplayDJ = dj;
            return new PlayableCharacter(player_data);
        }
        catch(x){
            trace('Couldn\'t pull $playableCharId: ${x.message}');
            lastError = '$playableCharId: ${x.message}';
            return null;
        }
        
    }
    
    // return ALL characters avaliable (from current mod)
    /** id de personaje -> mod que lo aporta ("" = juego base). Se llena en listEntryIds(). */
    public var ownerMods:Map<String, String> = [];
    public function getOwnerMod(id:String):String return ownerMods.exists(id) ? ownerMods.get(id) : "";

    public function listEntryIds():Array<String> {
        ownerMods.clear();
        var allJsons:Array<String> = [];
        var previous:String = ModsHelper.getActiveMod();
        // Todo mod habilitado que tenga registry/players aporta personajes (no solo los "runsGlobally"),
        // y el mod activo siempre se incluye. FunkinPath.getPath ya resuelve registry/ en cualquier mod habilitado.
        var registry_mods = ModsHelper.getModsWithPlayersRegistry();
        for(mod in registry_mods){
            ModsHelper.loadModDir(mod);
            for(id in listJsons()) if(!allJsons.contains(id)){ allJsons.push(id); ownerMods.set(id, mod); }
        }
        ModsHelper.loadModDir("");
        #if LEGACY_PSYCH
        var basedCharFiles = NativeFileSystem.readDirectory("assets/registry/players");
        #else
        var basedCharFiles = NativeFileSystem.readDirectory("assets/shared/registry/players");
        #end
        for(s in basedCharFiles.filter(s -> s.endsWith(".json")).map(s -> s.substr(0,s.length-5)))
            if(!allJsons.contains(s)){ allJsons.push(s); ownerMods.set(s, ""); }
        ModsHelper.loadModDir(previous);
        return allJsons;
    }
    // This is only used to check if we should allow the player to open charSelect
    public function countUnlockedCharacters():Int {
        return 2;
    }
}