package hendrix.funkin.custom;

import hendrix.compatibility.funkin.FunkinPath;
import haxe.Json;

class PsliceRegistry {
    final regPath:String;
    public function new(registryName:String) {
        regPath = 'registry/$registryName';
    }
    /** Ruta equivalente en formato V-Slice: registry/players -> data/players, registry/ui/freeplay/styles -> data/ui/freeplay/styles */
    function altPath():String return 'data/' + regPath.substr('registry/'.length);

    function readJson(id:String):Dynamic {
        for (base in [regPath, altPath()]) {
            var char_path = FunkinPath.getPath('$base/$id.json');
            if(!NativeFileSystem.exists(char_path)) continue;
            var text = NativeFileSystem.getContent(char_path);
            return Json.parse(text);
        }
        return null;
    }
    function listJsons():Array<String> {
        var ids:Array<String> = [];
        for (base in [regPath, altPath()]) {
            try {
                var char_path = FunkinPath.getPath(base);
                if(!NativeFileSystem.exists(char_path)) continue;
                var basedCharFiles = NativeFileSystem.readDirectory(char_path);
                if(char_path == 'mods/$base'){
                    var nativeChars = NativeFileSystem.readDirectory(FunkinPath.getPath(base,true));
                    basedCharFiles = basedCharFiles.concat(nativeChars);
                }
                for(s in basedCharFiles)
                    if(s.endsWith(".json")){
                        var id = s.substr(0,s.length-5);
                        if(!ids.contains(id)) ids.push(id);
                    }
            } catch(e) {}
        }
        return ids;
    }
}
