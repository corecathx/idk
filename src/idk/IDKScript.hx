package idk;

class IDKScript {
    var interp:Interpreter;
    var parser:Parser;
    public function new(content:String) {
        sandboxTry(() -> {
            interp = new Interpreter(Parser.parse(Lexer.parse(content)), getDefaultVariables());
        });
    }

    public function execute() {
        if (interp == null) 
            return;
        sandboxTry(()->{
            interp.execute();
        });
    }

    function sandboxTry(job:Void->Void) {
        try {
            job();
        } catch (e) {
            Sys.println('error: ' + e.message);
        }
    }

    function getDefaultVariables() {
        var variables:Map<String, Dynamic> = [];
        variables.set('trace', (args, line) -> {
            trace('SCRIPT: [code.test:$line] ${args[0]}');
        });
        variables.set('println', (args, line) -> {
            Sys.println('${args[0]}');
        });
        variables.set('print', (args, line) -> {
            Sys.print('${args[0]}');
        });
        variables.set('input', (args, line) -> {
            Sys.print('${args[0]}');
            return Sys.stdin().readLine();
        });
        variables.set('date', (args, line) -> {
            return Date.now().toString();
        });
        return variables;
    }
}