%{
	#include <iostream>
	#include <string.h>
	#include <stdlib.h>
    #include <bits/stdc++.h>
    using namespace std;
	void yyerror(char *);
	int yylex(void);
    extern char *yytext;
    string lvalue;
    int line_number = 1;
    int t_num = 1, L_num = 1;
    bool is_global = true;
    string loop_start;
    map<string, bool> global_variables;
    map<string, bool> local_variables;
    struct Node {
        string content;
        string true_label, false_label, start_label, end_label;
        int flag = -1;      // -1 -> leaf, 0 -> AND, 1 -> OR, 2 -> NOT
        Node* left = NULL;
        Node* right = NULL;
        string arr = "";
        vector<string> code;
    };
    Node* curr_C;
    string gen_t()
    {
        string str = "t";
        str += to_string(t_num);
        t_num++;
        return str;
    }

    string gen_L()
    {
        string str = "L";
        str += to_string(L_num);
        L_num++;
        return str;
    }

    string gen_str(string s1 = "", string s2 = "", string s3 = "", string s4 = "", string s5 =  "", string s6 = "", string s7 = "", string s8 = ""){
        string s = "";
        s += s1 + s2 + s3 + s4 + s5 + s6 + s7 + s8;
        return s;
    }

    void genConditionList(Node* root)
    {
        if(root==NULL){
            yyerror("genConditionList called on NULL\n");
        }
        if(root->flag == -1){               // leaf Node
            (root->code).push_back(gen_str("if ","(",root->content,") ","goto ", root->true_label));
            (root->code).push_back(gen_str("goto ", root->false_label));
            return;
        }
        if(root->flag == 2) {               // NOT node
            // left child has opposite if - else labels
            if(root->left==NULL)
            {
                yyerror("NOT node has no left child!!!!!!!!\n");
            }
            (root->left)->true_label = root->false_label;
            (root->left)->false_label = root->true_label;
            
            genConditionList(root->left);
            for(auto str: (root->left)->code){
                (root->code).push_back(str);
            }
            return;
        }

        if(root->right==NULL || root->left==NULL){
            yyerror("AND/OR node missing child\n");
        }
        if(root->flag == 0) {                           // AND node  
            // left child has new if label, same else label
            (root->left)->true_label = gen_L();
            (root->left)->false_label = root->false_label;
        }
        if (root->flag == 1){                           // OR node
            // left child has same if label, new else label
            (root->left)->true_label = root->true_label;
            (root->left)->false_label = gen_L();
        }    
        genConditionList(root->left);

        // right child has same if else label for both AND & OR
        (root->right)->true_label = root->true_label;
        (root->right)->false_label = root->false_label;

        genConditionList(root->right);

        for(auto str: (root->left)->code){
            (root->code).push_back(str);
        }
        if(root->flag==0)
            (root->code).push_back(gen_str((root->left)->true_label,":"));
        if(root->flag==1)
            (root->code).push_back(gen_str((root->left)->false_label,":"));
        for(auto str: (root->right)->code){
            (root->code).push_back(str);
        }
    }

    void gen_expr(Node* lhs, Node* rhs1, string op, Node* rhs2) {
        for(auto str: rhs1->code){
            lhs->code.push_back(str);
        }
        for(auto str: rhs2->code){
            lhs->code.push_back(str);
        }
        lhs->content = gen_t();
        lhs->code.push_back(gen_str(lhs->content, " = ", rhs1->content, op, rhs2->content));
    }
%}

%union {
    int int_val;
    float float_val;
    char char_val;
    char *str_val;
    struct Node* node;
}

%token <str_val> IDENTIFIER STRING_LITERAL INT_CONST FLOAT_CONST CHAR_CONST

%token IF ELSE WHILE FOR RETURN PRINTF
%token INT STRING CHAR FLOAT VOID
%token EQ_OP NE_OP LE_OP GE_OP
%token EXP_OP INC_OP DEC_OP
%token OR AND NOT

%left   NOT
%left   OR
%left   AND
%right  '<' '>' EQ_OP NE_OP LE_OP GE_OP
%left   '+' '-'
%left   '*' '/'
%left   EXP_OP 
%left   INC_OP DEC_OP

%type<node> constant variable arithmetic_expression function_call string_l 
%type<node> condition condition_list expression condition_statement for_change
%type<node> print_parameters function_call_params function_parameter_list
%type<str_val> relop

%start program

%%

program: lines

lines:
    oneline
    | lines oneline 

oneline:
    variable_declaration ';'
    | function_declaration

type_specifier: VOID
    | STRING 
    | INT
    | CHAR
    | FLOAT

variable_declaration:
    type_specifier declaration_list

declaration_list:
    declaration_list ',' variable { 
        if(is_global) {
            cout << "global " << $3->content << $3->arr << endl;
            global_variables[$3->content] = true;
        } 
        local_variables[$3->content] = true; 
    }
    | declaration_list ',' variable '=' { 
            if(is_global) {
                cout << "global " << $3->content << $3->arr << endl;
                global_variables[$3->content] = true;
            }
            local_variables[$3->content] = true; 
        } expression {
            for(auto str: $6->code){
                cout << str << endl;
            }
            cout << $3->content << $3->arr  << " = " <<  $6->content << endl; 
        }
    | variable { 
        if(is_global) {
            cout << "global " << $1->content << $1->arr << endl;
            global_variables[$1->content] = true;
        } 
        local_variables[$1->content] = true; 
    }
    | variable '=' { 
            if(is_global) { 
                cout << "global " << $1->content << $1->arr <<endl; 
                global_variables[$1->content] = true;
            } 
            local_variables[$1->content] = true; 
        } expression { 
            for(auto str: $4->code){
                cout << str << endl;
            }
            cout << $1->content << $1->arr << " = " <<  $4->content << endl; 
        }

variable: 
    IDENTIFIER {
        $$ = new Node();
        $$->content = (string)$1;
    }
    | IDENTIFIER '[' expression ']' { 
        $$ = new Node();
        // for(auto str: $3->code){
        //     cout << str << endl;
        // }
        $$->content = (string)$1;
        $$->arr = gen_str("[", $3->content, "]");
    }
    | IDENTIFIER '[' ']' { 
        $$ = new Node();
        $$->content = (string)$1;
        $$->arr = gen_str("[", "]");
    }

function_declaration:
    type_specifier IDENTIFIER '(' function_parameter_list ')' {
        is_global = false; 
        local_variables = global_variables;
        cout << (string)$2 << ":" << endl;
        int param_num = 1;
        int l = ($4->code).size();
        for(int i = l-1; i>=0; i--)
        {
            cout <<  ($4->code)[i] << " = " << "param" << param_num << endl;
            local_variables[($4->code)[i]] = true;
            param_num++;
        }
    }
    '{' statements '}' 
    { 
        is_global = true; 
        local_variables.clear();
    }

function_parameter_list:
    function_parameter_list ',' type_specifier IDENTIFIER {
        $$ = new Node();
        ($$->code).push_back((string)$4);
        for(auto str: $1->code){
            ($$->code).push_back(str);
        }
        delete($1);
    }
    | function_parameter_list ',' type_specifier IDENTIFIER '[' ']' {
        $$ = new Node();
        ($$->code).push_back((string)$4);
        for(auto str: $1->code){
            ($$->code).push_back(str);
        }
        delete($1);
    }
    | type_specifier IDENTIFIER {
        $$ = new Node();
        ($$->code).push_back((string)$2);
    }
    | type_specifier IDENTIFIER '[' ']' {
        $$ = new Node();
        ($$->code).push_back((string)$2);
    }
    | { $$ = new Node(); }

statements: 
    | statements statement
 
statement:
    assignment_statement ';' 
    | condition_statement       
    | iteration_statement      
    | return_statement ';'      
    | printf_statement ';'
    | variable_declaration ';'
    | function_call ';'         
    | unary_expression ';'      

assignment_statement:
    variable '=' expression {
        for(auto str: $3->code) {
            cout << str << endl;
        }
        cout << $1->content << $1->arr << " = " <<  $3->content << endl;
        if(local_variables[$1->content]==false){
            cout << "undefined variable " << $1->content;
            exit(1);
        } 
        delete($1);
        delete($3);
    }

condition_statement:
    IF '(' condition_list ')' {
        // $3 is the root of condition list tree
        $3->true_label = gen_L();
        $3->false_label = gen_L();
        $3->end_label = gen_L();
        genConditionList($3);
        for(auto str: $3->code)
        {
            cout << str << endl;
        }
        cout << $3->true_label << ":" << endl;
    }
    body {
        cout << "goto " << $3->end_label <<endl;
        curr_C = $3;
    } else_part {
        cout << $3->end_label << ":" << endl;
    }
    
else_part:
    ELSE {
        cout << curr_C->false_label << ":" << endl;
        curr_C = NULL;
    } body 
    | {
        cout << curr_C->false_label << ":" << endl;
        curr_C = NULL;
    }


condition_list:
    condition_list AND condition_list {
        $$ = new Node();
        $$->flag = 0;
        $$->left = $1; 
        $$->right = $3; 
    }
    | condition_list OR condition_list {
        $$ = new Node();
        $$->flag = 1;
        $$->left = $1;
        $$->right = $3; 
    }
    | condition { 
        $$ = $1; 
    }
    | '(' condition_list ')' {
        $$ = $2;
    }
    | NOT '(' condition_list ')' {
        $$ = new Node();
        $$->flag = 2;
        $$->left = $3; 
    }

condition: 
    expression relop expression {
        $$ = new Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        $$->code.push_back(gen_str($$->content, " = ", $1->content, (string)$2, $3->content));
    }

expression:
    constant {
        $$ = new Node();
        $$->content = gen_t();
        $$->code.push_back(gen_str($$->content, " = ", $1->content));
    }
    | variable {
        $$ = new Node();
        if(local_variables[$1->content]==false){
            cout << "undefined variable " << $1->content;
            exit(1);
        }
        $$->content = gen_t();
        $$->code.push_back(gen_str($$->content, " = ", $1->content));
    }
    | function_call { $$ = $1; }
    | '(' expression ')' { $$ = $2; }
    | arithmetic_expression { $$ = $1; }
    
arithmetic_expression:
    expression '+' expression {
        $$ = new Node();
        gen_expr($$, $1, " + ", $3);
        delete($1); delete($3);
    }
    | expression '-' expression {
        $$ = new Node();
        gen_expr($$, $1, " - ", $3);
        delete($1); delete($3);
    }
    | expression '*' expression {
        $$ = new Node();
        gen_expr($$, $1, " * ", $3);
        delete($1); delete($3);
    }
    | expression '/' expression {
        $$ = new Node();
        gen_expr($$, $1, " / ", $3);
        delete($1); delete($3);
    }
    | expression EXP_OP expression {
        $$ = new Node();
        gen_expr($$, $1, " ** ", $3);
        delete($1); delete($3);
    }

relop: EQ_OP    { $$ = " == "; }
    | NE_OP     { $$ = " != "; }
    | LE_OP     { $$ = " <= "; }
    | GE_OP     { $$ = " >= "; }
    | '<'       { $$ = " < "; }
    | '>'       { $$ = " > "; }

body:
    '{' statements '}'
    | statement

iteration_statement:
    while_loop
    | for_loop

while_loop: 
    WHILE {
        loop_start = gen_L();
        cout << loop_start << ":" << endl;
    } '(' condition_list ')' {
        $4->start_label = loop_start;
        $4->true_label = gen_L();
        $4->false_label = gen_L();
        genConditionList($4);
        for(auto str: $4->code)
        {
            cout << str << endl;
        }
        cout << $4->true_label << ":" << endl;
    } body {
        cout << "goto " << $4->start_label <<endl
            << $4->false_label << ":" << endl;
    }

for_loop: 
    FOR  '(' for_assign ';' {
        loop_start = gen_L();
        cout << loop_start << ":" << endl;
    }
    condition_list {
        $6->start_label = loop_start;
        $6->true_label = gen_L();
        $6->false_label = gen_L();
        genConditionList($6);
        for(auto str: $6->code)
        {
            cout << str << endl;
        }
        cout << $6->true_label << ":" << endl;
    } ';'
    for_change ')' 
    body {
        for(auto str: $9->code){
            cout << str << endl;
        }
        cout << "goto " << $6->start_label <<endl
            << $6->false_label << ":" << endl;
    }

for_assign:
    assignment_statement
    | type_specifier assignment_statement
    | /* empty */

for_change:
    variable '=' expression {
        $$ = new Node();
        for(auto str: $3->code) {
            $$->code.push_back(str);
        }
        $$->code.push_back(gen_str($1->content, $1->arr, " = ", $3->content));
        if(local_variables[$1->content]==false){
            cout << "undefined variable " << $1->content;
            exit(1);
        } 
    }
    | { $$ = new Node(); }

return_statement:
    RETURN expression { 
        for(auto str: $2->code){
            cout << str << endl;
        }
        cout << "retval = " << $2->content << endl;
        cout << "return" << endl;
    }
    | RETURN {
        cout << "return" << endl;   
    }

printf_statement:
    PRINTF '(' string_l print_parameters ')' {
        int param_num = 1;
        cout << "param" << param_num << " = " << $3->content << endl;
        for(auto str: $4->code)
        {
            cout << "param" << param_num << " = " << str << endl;
            param_num++;
        }
        cout << "call printf" << endl;
    }

string_l: STRING_LITERAL {
        $$ = new Node();
        cout << "t" << t_num << " = "<< (string)$1 << endl;
        $$->content = gen_t();
    }

print_parameters:
    ',' expression print_parameters {
        $$ = new Node();
        for(auto str: $2->code){
            cout << str << endl;
        }
        ($$->code).push_back($2->content);
        for(auto str: $3->code){
            ($$->code).push_back(str);
        }
    }
    | { $$ = new Node(); }

function_call:
    IDENTIFIER '(' function_call_params ')' {
        int param_num = 1;
        int l = ($3->code).size();
        for(int i = l-1; i>=0; i--)
        {
            cout << "param" << param_num << " = " << ($3->code)[i] << endl;
            param_num++;
        }
        cout << "call " << (string)$1 << endl;
        $$ = new Node();
        cout << "t" << t_num <<" = "<< "retval" << endl;
        $$->content = gen_t();
    }

function_call_params:
    function_call_params ',' expression {
        for(auto str: $3->code){
            cout << str << endl;
        }
        $$ = new Node();
        ($$->code).push_back($3->content);
        for(auto str: $1->code){
            ($$->code).push_back(str);
        }
    }
    | expression {
        for(auto str: $1->code){
            cout << str << endl;
        }
        $$ = new Node();
        ($$->code).push_back($1->content);
    }
    | { $$ = new Node(); }

unary_expression: 
    IDENTIFIER INC_OP
    | IDENTIFIER DEC_OP 
    | INC_OP IDENTIFIER 
    | DEC_OP IDENTIFIER

constant: 
    INT_CONST { $$ = new Node(); $$->content = (string)$1; }
    | '-' INT_CONST { $$ = new Node(); string str = "-"; str += (string)$2;  $$->content = str; }
    | FLOAT_CONST { $$ = new Node(); $$->content = (string)$1; }
    | '-' FLOAT_CONST { $$ = new Node(); string str = "-"; str += (string)$2;  $$->content = str; }
    | CHAR_CONST { $$ = new Node(); $$->content = (string)$1; }
    | STRING_LITERAL { $$ = new Node(); $$->content = (string)$1; }

%%

void yyerror(char *s) {
    fprintf(stderr, "syntax error: line %d\n", line_number);
    exit(1);
}

int main() {
    yyparse();
    return 0;
}
