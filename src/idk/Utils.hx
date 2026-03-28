package idk;

import idk.Types;

class Utils {
    public static function isNumeric(str:String):Bool {
        if (str.length > 1) throw "invalid isNumeric usage";
        return (str >= "0" && str <= "9");
    }

    public static function isAlphabet(str:String):Bool {
        if (str.length > 1) throw "invalid isAlphabet usage";
        return (str >= "a" && str <= "z") || (str >= "A" && str <= "Z");
    }

    public static function isOperator(token:Token):Bool {
        return token == TAdd || token == TSubtract || token == TMultiply || token == TDivide;
    }
    
    // public static function operatorType(token:Token):Token {
    //     for (type in [TAdd, TSubtract, TMultiply, TDivide]) {
    //         if (token == type) 
    //             return type;
    //     }
    //     return null;
    // }
}