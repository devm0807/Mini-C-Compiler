%{
	#include "y.tab.h"
    #include <stdlib.h>
    using namespace std;

    extern char mytext[];
    void yyerror(char *);
    extern int line_number;
%}

digit       [0-9]
letter      [a-zA-Z_]
int_const   {digit}+
char_const  \'([^\']|\\\'|\\0|\\\\|\\n)\'

string      \"([^\"]|\\\")*\"

header      \#include[ ]*\<stdio.h\>

%%

{header}	{ return HEADER; }

"if"        { return IF; }
"else"      { return ELSE; }
"while"     { return WHILE; }
"return"    { return RETURN; }
"printf"    { return PRINTF; }
"int"       { return INT; }
"char"      { return CHAR; }

"=="        { return EQEQ; }
"!="        { return NEQ; }
"<="        { return LE; }
">="        { return GE; }
"<"         { return LT; }
">"         { return GT; }

"+"         { return PLUS; }
"-"         { return MINUS; }
"*"         { return MULT; }
"/"         { return DIV; }
"++"        { return INC_OP; }
"--"        { return DEC_OP; }

"||"        { return OR; }
"&&"        { return AND; }
"!"         { return NOT; }

"="         { return '='; }
";"         { return ';'; }
","         { return ','; }
"("         { return '('; }
")"         { return ')'; }
"{"         { return '{'; }
"}"         { return '}'; }
"["         { return '['; }
"]"         { return ']'; }

{int_const}      { yylval.str_val = strdup(yytext); return INT_CONST; }
{char_const}     { yylval.str_val = strdup(yytext); return CHAR_CONST; }

{letter}({letter}|{digit})*  { yylval.str_val = strdup(yytext); return ID; }

{string}    { yylval.str_val = strdup(yytext); return QUOTED_STRING; }

"//".*\n                   { line_number++; }
"/*"([^*]|\*+[^*/])*\*+"/" { }

[ \t]+  ; // ignore whitespace

[\n\r]      { line_number++; }

.           { printf("%s: ",yytext);yyerror("unknown character"); }

%%

int yywrap(void) {
    return 1;
}