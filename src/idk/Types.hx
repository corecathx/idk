package idk;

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