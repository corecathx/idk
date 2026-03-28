package; 

import idk.IDKScript;
import haxe.Log;
import sys.io.File;

class Main {
    static var DEBUG:Bool = false;
    static function main() {
        var file:String = "code.idk";
        var code:String = File.getContent(file).replace('\r', '');
        if (!DEBUG) {
            var oldTrace = Log.trace;
            Log.trace = (v:Dynamic, ?infos) -> {
                if (!StringTools.startsWith(v, 'SCRIPT: ') 
                    && !StringTools.startsWith(v, 'error: '))
                    return;
                Sys.println(StringTools.replace(v,"SCRIPT: ", ""));
                // oldTrace(v, infos);
            }
        }
        try {
            var script:IDKScript = new IDKScript(code);
            script.execute();
        } catch (e) {
            trace("error: " + e);
        }

        // trace("from " + code);
        // trace("---");
        // try {
        //     var tokens:Array<TokenWrapper> = parse(code);
        //     trace("to " + tokens);
        //     var ast:Array<AST> = parseTokens(tokens);
        //     trace("... ast: " + ast);
        //     trace('interpreting....');
        //     interpret(ast);
        //     trace("variables: " + variables);
            
        // } catch (e) {
        //     trace("error: " + e);
        // }

    }    


}
