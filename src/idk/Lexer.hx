package idk;

import idk.Types;

class Lexer {
    public static function parse(content:String):Array<TokenWrapper> {
        trace("start parsing content");
        var i:Int = 0;
        var line:Int = 1;

        var tokens:Array<TokenWrapper> = [];
        while (i < content.length) {
            var char:String = content.charAt(i);

            // spaces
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
                    if (content.charAt(i) == "\\") {
                        switch (content.charAt(i + 1)) {
                            case "'": string += "'";
                            case '"': string += '"';
                            case 'n': string += '\n';
                            case 't': string += '\t';
                            case '\\': string += '\\';
                            default: string += content.charAt(i + 1);
                        }
                        i += 2;
                        continue;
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
                    case "fn": tokens.push({token: TFunction, line: line});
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

        trace('tokens: $tokens');
        return tokens;
    }
}