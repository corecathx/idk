package idk;

import idk.Types;

class Parser {
    
    // parser
    public static function parse(tokens:Array<TokenWrapper>):Array<AST> {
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
                    if (i + 1 < tokens.length) {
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
                        } else {
                            i++;
                        }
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
                                    var depth = 0;
                                    while (i < tokens.length) {
                                        var token:TokenWrapper = tokens[i];
                                        switch (token.token) {
                                            case TOpenCurlyBracket:
                                                depth++;
                                                funcBody.push(token);
                                            case TCloseCurlyBracket:
                                                if (depth == 0) break;
                                                depth--;
                                                funcBody.push(token);
                                            default:
                                                funcBody.push(token);
                                        }
                                        i++;
                                    }
                                    funcAst = parse(funcBody);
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
                    expect(tokens, i + 1, TSemicolon);
                    i++;
                case TString(value):
                    expect(tokens, i + 1, TSemicolon);
                    i++;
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
                elseBody = parse(elseTokens);
            }
        }
        return {ast: AIf(condition, parse(ifBody), elseBody), consumed: i};
    }

    static function expect(tokens:Array<TokenWrapper>, i:Int, expected:Token):Void {
        if (i >= tokens.length) {
            // peek back a bit
            throw 'expected ${explainToken(expected)} but got end of file at line ${tokens[i-1].line}';
            return;
        }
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
                if (startIndex + 1 < expression.length) {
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
                }
            case TNumber(value): // if it's a number
                ast = ANumber(value); // just assign
            case TString(value): // if it's a string
                ast = AString(value); // just assign
            case TOpenParenthesis:
                depth++;
                var inner = parseExpression(expression, startIndex + depth);
                ast = inner.result;
                depth += inner.processed;
                depth++;
                return {result: ast, processed: depth}; 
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
}