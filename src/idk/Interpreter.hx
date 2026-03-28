package idk;

import idk.Types;

class Interpreter {
    public static function interp(asts:Array<AST>, ?defaultVariables:Map<String, Dynamic>):Dynamic {
        return new Interpreter(asts, defaultVariables).execute();
    }
    public var variables:Map<String, Dynamic> = [];
    public var asts:Array<AST> = [];

    public function new(asts:Array<AST>, ?defaultVariables:Map<String, Dynamic>) {
        this.asts = asts;
        if (defaultVariables != null)
            variables = defaultVariables;
    }

    public function execute():Dynamic {
        trace("start interpreting");
        trace("  variables: " + variables);
        for (ast in asts) {
            switch (ast) {
                case AIdentifier(name):
                    if (!variables.exists(name))
                        throw 'variable $name is not defined';
                case AAssign(name, value):
                    // we must calculate the value first...
                    variables.set(name, evalExpression(value));
                case AFunctionDef(name, args, body):
                    variables.set(name, (values:Array<Dynamic>, line:Int) -> {
                        var localVars:Map<String, Dynamic> = [for (k => v in variables) k => v];
                        for (index => argName in args) localVars.set(argName, values[index]);
                        return new Interpreter(body, localVars).execute();
                    });
                case AFunctionCall(name, values, line):
                    if (!variables.exists(name))
                        throw 'function $name does not exist';
                    var fn = variables.get(name);
                    fn(values.map(val -> evalExpression(val)), line);
                case AReturn(value):
                    return evalExpression(value);
                case AIf(condition, body, elseBody):
                    if (evalExpression(condition) == true) {
                        var r = interp(body, variables);
                        if (r != null) return r;
                    } else if (elseBody != null) {
                        var r = interp(elseBody, variables);
                        if (r != null) return r;
                    }
                default:
            }
        }
        return null;
    }

    function evalExpression(ast:AST):Dynamic {
        switch (ast) {
            case ANumber(value):
                return value;
            case AString(value):
                return value;
            case AFunctionCall(name, values, line):
                if (!variables.exists(name))
                    throw 'function $name does not exist';
                var fn = variables.get(name);
                return fn(values.map(val -> evalExpression(val)), line);
            case AAdd(left, right):
                return evalExpression(left) + evalExpression(right);
            case ASubtract(left, right):
                return evalExpression(left) - evalExpression(right);
            case AMultiply(left, right):
                return evalExpression(left) * evalExpression(right);
            case ADivide(left, right):
                return evalExpression(left) / evalExpression(right);
            case AIdentifier(value):
                if (!variables.exists(value))
                    throw 'variable $value is not defined';
                return variables.get(value);
            case AEqualEqual(left, right): 
                return evalExpression(left) == evalExpression(right);
            case ALessThan(left, right): 
                return evalExpression(left) < evalExpression(right);
            case AGreaterThan(left, right): 
                return evalExpression(left) > evalExpression(right);
            default:
                return 0;
        }
    }
}