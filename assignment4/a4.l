%{
	#include "y.tab.h"
    #include <stdlib.h>
    using namespace std;

    extern char mytext[];
    void yyerror(char *);
    extern int line_number;
%}

%%


"if"        { return IF; }
"goto"      { return GOTO; }
"print"     { return PRINT; }
"read"      { return READ; }

"=="        { return EQEQ; }
"!="        { return NEQ; }
"<="        { return LE; }
">="        { return GE; }
"<"         { return LT; }
">"         { return GT; }

"+"         { return '+'; }
"-"         { return '-'; }
"*"         { return '*'; }
"/"         { return '/'; }
"!"         { return '!'; }
"="         { return '='; }

":"         { return ':'; }

[0-9]+      { yylval.int_val = atoi(yytext); return INT_LIT; }

[a-zA-Z][a-zA-Z0-9]*  { yylval.str_val = strdup(yytext); return ID; }


[ \t]+  ; // ignore whitespace

[\n\r]      { }

.           { printf("%s: ",yytext);yyerror("unknown character"); }

%%

int yywrap(void) {
    return 1;
}