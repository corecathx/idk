package; 

import haxe.Log;
import sys.io.File;

class Main {
    static var variables:Map<String, Dynamic> = [];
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
        variables.set('print', (args, line) -> {
            trace('SCRIPT: [code.test:$line] ${args[0]}');
        });
        variables.set('date', (args, line) -> {
            return Date.now().toString();
        });
        trace("from " + code);
        trace("---");
        try {
            var tokens:Array<TokenWrapper> = parse(code);
            trace("to " + tokens);
            var ast:Array<AST> = parseTokens(tokens);
            trace("... ast: " + ast);
            trace('interpreting....');
            interpret(ast);
            trace("variables: " + variables);
            
        } catch (e) {
            trace("error: " + e);
        }

    }    

    // lexer
    static function parse(content:String):Array<TokenWrapper> {
        trace("start parsing content");
        var i:Int = 0;
        var line:Int = 1;

        var tokens:Array<TokenWrapper> = [];
        while (i < content.length) {
            var char:String = content.charAt(i);

            // fuck spaces
            if (char == ' ' || char == "\n") {
                i++;
                if (char == "\n") line+=1;
                continue;
            }

            // comments
            if (char == '/' && content.charAt(i + 1) == '/') {
                while (i < content.length && content.charAt(i) != '\n') {
                    i++;
                }
                continue;
            }

            // numbers
            // detect if we found a number
            if (Utils.isNumeric(char)) {
                var num:String = "";
                // ... then check if the rest after our number is still a number.
                var seenDecimal:Bool = false;
                while (i < content.length 
                    && (Utils.isNumeric(content.charAt(i)) || content.charAt(i) == '.')) {
                    if (content.charAt(i) == '.') {
                        if (seenDecimal)
                            throw "invalid decimal syntax";
                        seenDecimal = true;
                    }

                    num += content.charAt(i);
                    i++;
                }
                tokens.push({token: TNumber(Std.parseFloat(num)), line: line});
                continue;
            }

            // strings
            if (char == '"' || char == "'") {
                var string:String = "";
                i++;
                while (i < content.length) {
                    if (content.charAt(i) == char) {
                        break;
                    }
                    string += content.charAt(i);
                    i++;
                }
                tokens.push({token: TString(string), line: line});
                i++;
                continue;
            }

            // identifiers
            // same thing as number, except we detect if we found an alpabet
            if (Utils.isAlphabet(char)) {
                var identifier:String = "";
                // ... then check if the rest after our number is still an alphabet.
                while (i < content.length 
                    && (Utils.isAlphabet(content.charAt(i))
                        || Utils.isNumeric(content.charAt(i))
                        || content.charAt(i) == "_")) {
                    identifier += content.charAt(i);
                    i++;
                }
                switch (identifier) {
                    case "function": tokens.push({token: TFunction, line: line});
                    case "return": tokens.push({token: TReturn, line: line});
                    case "if": tokens.push({token: TIf, line: line});
                    case "else": tokens.push({token: TElse, line: line});
                    default: tokens.push({token: TIdentifier(identifier), line: line});
                }
                
                continue;
            }

            // operators
            if (char == "=") {
                if (content.charAt(i + 1) == "=") {
                    tokens.push({token: TEqualEqual, line: line});
                    i++;
                } else {
                    tokens.push({token: TEquals, line: line});
                }
            } else if (char == "<") tokens.push({token: TLessThan, line: line});
            else if (char == ">") tokens.push({token: TGreaterThan, line: line});
            else if (char == "+") tokens.push({token: TAdd, line: line});
            else if (char == "-") tokens.push({token: TSubtract, line: line});
            else if (char == "/") tokens.push({token: TDivide, line: line});
            else if (char == "*") tokens.push({token: TMultiply, line: line});
            // stuff that's important for syntax
            else if (char == '(') tokens.push({token: TOpenParenthesis, line: line});
            else if (char == ')') tokens.push({token: TCloseParenthesis, line: line});
            else if (char == '{') tokens.push({token: TOpenCurlyBracket, line: line});
            else if (char == '}') tokens.push({token: TCloseCurlyBracket, line: line});
            else if (char == ';') tokens.push({token: TSemicolon, line: line});
            else if (char == ',') tokens.push({token: TComa, line: line});
            else throw 'what the hell is $char???';

            i++;
        }

        return tokens;
    }

    // parser
    static function parseTokens(tokens:Array<TokenWrapper>):Array<AST> {
        trace('start parsing tokens');
        
        var i:Int = 0;

        var asts:Array<AST> = [];
        while (i < tokens.length) {
            var current:Token = tokens[i].token;
            trace('  working on $current');
            // we check current token's... token type
            switch (current) {
                case TIdentifier(name): // if it's an identifier
                    // by default it means we just call it
                    var tempAST:AST = AIdentifier(name);
                    var nextToken:Token = tokens[i + 1].token;
                    if (nextToken == TEquals) { // assign
                        var parsedExpression = parseExpression(tokens, i + 2);
                        tempAST = AAssign(name, parsedExpression.result);
                        i += parsedExpression.processed + 2;
                    } else if (nextToken == TOpenParenthesis) { // function
                        var callLine:Int = tokens[i + 1].line;
                        var argAsts:Array<AST> = [];
                        i += 2;
                        while (i < tokens.length) {
                            switch (tokens[i].token) {
                                case TComa:
                                    i++;
                                case TCloseParenthesis:
                                    i++;
                                    break;
                                default:
                                    var parsed = parseExpression(tokens, i);
                                    argAsts.push(parsed.result);
                                    i += parsed.processed;
                                    trace('after parsing arg, i is now: $i, token there: ' + tokens[i]);

                            }
                        }
                        tempAST = AFunctionCall(name, argAsts, callLine);
                    }
                    expect(tokens, i, TSemicolon);
                    i++;
                    asts.push(tempAST);
                    continue;
                case TFunction:
                    switch (tokens[i + 1].token) {
                        case TIdentifier(name):
                            var funcName:String = name;
                            if (tokens[i + 2].token == TOpenParenthesis) {
                                i += 2;
                                var args:Array<String> = [];
                                var funcBody:Array<TokenWrapper> = [];
                                var funcAst:Array<AST> = [];
                                while (i < tokens.length) {
                                    var token:Token = tokens[i].token;
                                    switch (token) {
                                        case TIdentifier(name):
                                            args.push(name);
                                            case TCloseParenthesis:
                                            break;
                                        default:
                                    }
                                    i++;
                                }
                                i++;
                                
                                if (tokens[i].token == TOpenCurlyBracket) {
                                    i++;
                                    while (i < tokens.length) {
                                        var token:TokenWrapper = tokens[i];
                                        switch (token.token) {
                                            case TCloseCurlyBracket:
                                                break;
                                            default:
                                                funcBody.push(token);
                                        }
                                        i++;
                                    }
                                    funcAst = parseTokens(funcBody);
                                    asts.push(AFunctionDef(funcName, args, funcAst));
                                } else {
                                    throw "expected function body";
                                }
                            }
                        default:
                            throw "expected function name";
                    }
                    continue;
                case TReturn:
                    var nextToken:Token = tokens[i + 1].token;
                    var returnValue:AST = null;
                    switch (nextToken) {
                        default:
                            var parsed = parseExpression(tokens, i + 1);
                            returnValue = parsed.result;
                            i += parsed.processed + 1;
                    }
                    expect(tokens, i, TSemicolon);
                    i++;
                    asts.push(AReturn(returnValue));
                case TIf:
                    var result = parseIf(tokens, i);
                    asts.push(result.ast);
                    i = result.consumed;
                    continue;
                case TNumber(value):
                case TSemicolon:
                case TString(value):
                default:
            }

            i++;
        }
        return asts;
    }

    // ifs use separate function here cuz there's else if :b
    static function parseIf(tokens:Array<TokenWrapper>, i:Int):{ast:AST, consumed:Int} {
        i += 2; // skip if (
        var condTokens:Array<TokenWrapper> = [];
        while (i < tokens.length && tokens[i].token != TCloseParenthesis) {
            condTokens.push(tokens[i]);
            i++;
        }
        i++; // skip )
        var condition = parseExpression(condTokens, 0).result;
        var ifBody:Array<TokenWrapper> = [];
        if (tokens[i].token == TOpenCurlyBracket) {
            i++;
            while (i < tokens.length && tokens[i].token != TCloseCurlyBracket) {
                ifBody.push(tokens[i]);
                i++;
            }
        }
        var elseBody:Array<AST> = null;
        if (i + 1 < tokens.length && tokens[i + 1].token == TElse) {
            i += 2; // skip "} else"
            if (tokens[i].token == TIf) {
                // else if
                var nested = parseIf(tokens, i);
                elseBody = [nested.ast];
                i = nested.consumed;
            } else if (tokens[i].token == TOpenCurlyBracket) {
                var elseTokens:Array<TokenWrapper> = [];
                i++;
                while (i < tokens.length && tokens[i].token != TCloseCurlyBracket) {
                    elseTokens.push(tokens[i]);
                    i++;
                }
                elseBody = parseTokens(elseTokens);
            }
        }
        return {ast: AIf(condition, parseTokens(ifBody), elseBody), consumed: i};
    }

    static function expect(tokens:Array<TokenWrapper>, i:Int, expected:Token):Void {
        if (i >= tokens.length) return;
        if (tokens[i].token != expected)
            throw 'expected ${explainToken(expected)} but got ${explainToken(tokens[i].token)} at line ${tokens[i].line}';
    }

    static function explainToken(token:Token):String {
        return switch (token) {
            case TIdentifier(name): '"$name"';
            case TNumber(value): 'number $value';
            case TString(value): 'string "$value"';
            case TFunction: 'keyword "function"';
            case TIf: 'keyword "if"';
            case TReturn: 'keyword "return"';
            case TOpenParenthesis: '"("';
            case TCloseParenthesis: '")"';
            case TOpenCurlyBracket: '"{"';
            case TCloseCurlyBracket: '"}"';
            case TComa: '","';
            case TSemicolon: '";"';
            case TAdd: '"+"';
            case TSubtract: '"-"';
            case TMultiply: '"*"';
            case TDivide: '"/"';
            case TEquals: '"="';
            default: 'unknown token $token';
        }
    }

    static function parsePrimary(expression:Array<TokenWrapper>, startIndex:Int):{result:AST, processed:Int} {
        trace("start parsing expression, startIndex at " + startIndex);
        var ast:AST = null;
        var depth:Int = 0;
        switch (expression[startIndex].token) {
            case TIdentifier(name): // if it's an identifier
                ast = AIdentifier(name); // just assign
                var nextToken:Token = expression[startIndex + 1].token;
                if (nextToken == TOpenParenthesis) { // function
                    var callLine:Int = expression[startIndex].line;
                    var argAsts:Array<AST> = [];
                    depth += 2;
                    while (startIndex + depth < expression.length) {
                        trace('depth: $depth, token: ' + expression[startIndex + depth]);
                        switch (expression[startIndex + depth].token) {
                            case TComa:
                                depth++;
                            case TCloseParenthesis:
                                break;
                            default:
                                var parsed = parseExpression(expression, startIndex + depth);
                                argAsts.push(parsed.result);
                                depth += parsed.processed;
                        }
                    }
                    ast = AFunctionCall(name, argAsts, callLine);
                }
            case TNumber(value): // if it's a number
                ast = ANumber(value); // just assign
            case TString(value): // if it's a string
                ast = AString(value); // just assign
            case TOpenParenthesis:
                depth++; // skip the (
                var inner = parseExpression(expression, startIndex + depth);
                ast = inner.result;
                depth += inner.processed;
                depth++; // skip the )
                return {result: ast, processed: depth}; // return early, skip the depth++ below
            default: 
        }
        depth++;
        return {result: ast, processed: depth};
    }

    static function parseTerm(tokens:Array<TokenWrapper>, startIndex:Int):{result:AST, processed:Int} {
        var left = parsePrimary(tokens, startIndex);
        var depth = left.processed;
        while (startIndex + depth < tokens.length) {
            var op = tokens[startIndex + depth].token;
            if (op != TMultiply && op != TDivide) break;
            depth++;
            var right = parsePrimary(tokens, startIndex + depth);
            depth += right.processed;
            left = {result: op == TMultiply ? AMultiply(left.result, right.result) : ADivide(left.result, right.result), processed: depth};
        }
        return left;
    }

    static function parseComparison(tokens:Array<TokenWrapper>, startIndex:Int):{result:AST, processed:Int} {
        var left = parseTerm(tokens, startIndex);
        var depth = left.processed;
        if (startIndex + depth < tokens.length) {
            var op = tokens[startIndex + depth].token;
            if (op == TEqualEqual || op == TLessThan || op == TGreaterThan) {
                depth++;
                var right = parseTerm(tokens, startIndex + depth);
                depth += right.processed;
                left = {result: switch(op) {
                    case TEqualEqual: AEqualEqual(left.result, right.result);
                    case TLessThan: ALessThan(left.result, right.result);
                    case TGreaterThan: AGreaterThan(left.result, right.result);
                    default: left.result;
                }, processed: depth};
            }
        }
        return left;
    }

    static function parseExpression(tokens:Array<TokenWrapper>, startIndex:Int):{result:AST, processed:Int} {
        var left = parseComparison(tokens, startIndex);
        var depth = left.processed;
        while (startIndex + depth < tokens.length) {
            var op = tokens[startIndex + depth].token;
            if (op != TAdd && op != TSubtract) break;
            depth++;
            var right = parseTerm(tokens, startIndex + depth);
            depth += right.processed;
            left = {result: op == TAdd ? AAdd(left.result, right.result) : ASubtract(left.result, right.result), processed: depth};
        }
        return left;
    }

    static function interpret(asts:Array<AST>):Dynamic {
        trace("start interpreting");
        for (ast in asts) {
            switch (ast) {
                case AAssign(name, value):
                    // we must calculate the value first...
                    variables.set(name, evalExpression(value));
                case AFunctionDef(name, args, body):
                    variables.set(name, (values:Array<Dynamic>, line:Int) -> {
                        // save old values first
                        var saved:Map<String, Dynamic> = [for (argName in args) argName => variables.get(argName)];
                        for (index => argName in args) variables.set(argName, values[index]);
                        var valueReturned = interpret(body);
                        // ... then restore once we;'ve interpreted the body
                        for (argName in args) {
                            if (saved[argName] != null) variables.set(argName, saved[argName]);
                            else variables.remove(argName);
                        }
                        return valueReturned;
                    });
                case AFunctionCall(name, values, line):
                    if (!variables.exists(name))
                        throw 'function $name does not exist';
                    var fn = variables.get(name);
                    fn(values.map(val -> evalExpression(val)), line);
                case AReturn(value):
                    return evalExpression(value);
                case AIf(condition, body, elseBody):
                    if (evalExpression(condition) == true)
                        interpret(body);
                    else if (elseBody != null)
                        interpret(elseBody);
                default:
            }
        }
        return null;
    }

    static function evalExpression(ast:AST):Dynamic {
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

typedef TokenWrapper = {
    token:Token,
    line:Int
}

enum Token {
    TIdentifier(name:String);
    TNumber(value:Float);
    TString(value:String);

    TFunction;
    TIf;
    TElse;
    TEqualEqual; 
    TLessThan;
    TGreaterThan;
    TReturn;

    TOpenParenthesis;
    TCloseParenthesis;
    TOpenCurlyBracket;
    TCloseCurlyBracket;
    TComa;
    TSemicolon;

    TAdd;
    TSubtract;
    TMultiply;
    TDivide;
    TEquals;
}

enum AST {
    AAssign(name:String, value:AST);
    AIdentifier(name:String);
    
    AFunctionDef(name:String, args:Array<String>, body:Array<AST>);
    AFunctionCall(name:String, args:Array<AST>, line:Int);

    AIf(condition:AST, body:Array<AST>, elseBody:Array<AST>);
    AEqualEqual(left:AST, right:AST);
    ALessThan(left:AST, right:AST);
    AGreaterThan(left:AST, right:AST);

    AReturn(value:AST);

    ANumber(value:Float);
    AString(value:String);

    AAdd(left:AST, right:AST);
    ASubtract(left:AST, right:AST);
    AMultiply(left:AST, right:AST);
    ADivide(left:AST, right:AST);
}