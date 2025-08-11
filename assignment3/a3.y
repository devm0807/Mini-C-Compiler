%{
    #include <iostream>
    #include <string.h>
    #include <stdlib.h>
    #include <bits/stdc++.h>
    using namespace std;
        void yyerror(char *);
        int yylex(void);
    extern char *yytext;
    int line_number = 1;

    int t_num = 1, L_num = 1;
    int fmt_num = 1;

    int local_space = 0;

    bool is_global = true;
    string loop_start;

    map<string, string> fmt_strings;
    map<string, string> global_variables;   // variable name mapped to size
    map<string, bool> local_variables;

    map<string, int> char_arr_type;         // 1 is global, 2 is local
    set<string> param_char_arrays;

    map<string, string> stack_loc;

    struct Node {
        string content;
        string true_label, false_label, start_label, end_label;
        int flag = -1;      // -1 -> leaf, 0 -> AND, 1 -> OR, 2 -> NOT
        Node* left = NULL;
        Node* right = NULL;
        string arr = "";
        string relop = "";
        vector<string> code;
        vector<string> params;
        void append_codes(Node* rhs1 = NULL, Node* rhs2 = NULL){
            if(rhs1!=NULL){
                for(auto str: rhs1->code){
                    code.push_back(str);
                }
            }
            if(rhs2!=NULL){
                for(auto str: rhs2->code){
                    code.push_back(str);
                }
            }
        }
    };
    stack<Node*> curr_C;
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

    string gen_fmt(){
        string str = "fmt";
        str += to_string(fmt_num);
        fmt_num++;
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
            if(root->relop==">") {
                (root->code).push_back(gen_str("\t","jg  \t",root->true_label));
            } else if(root->relop=="<") {
                (root->code).push_back(gen_str("\t","jl  \t",root->true_label));
            } else if(root->relop==">=") {
                (root->code).push_back(gen_str("\t","jge \t",root->true_label));
            } else if(root->relop=="<=") {
                (root->code).push_back(gen_str("\t","jle \t",root->true_label));
            } else if(root->relop=="!=") {
                (root->code).push_back(gen_str("\t","jne \t",root->true_label));
            } else if(root->relop=="==") {
                (root->code).push_back(gen_str("\t","je  \t",root->true_label));
            } else {
                cout << "unknown relop "<<root->relop<<"\n";
                (root->code).push_back(gen_str("\t","unknown relop "));
            }
            (root->code).push_back(gen_str("\t","jmp \t",root->false_label));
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

        lhs->code.push_back(gen_str("\t","movl\t", stack_loc[rhs1->content], ", ", "%eax"));
        if(op=="/") lhs->code.push_back(gen_str("\t","cdq"));
        lhs->code.push_back(gen_str("\t","movl\t", stack_loc[rhs2->content], ", ", "%ebx"));

        if(op=="+"){
            lhs->code.push_back(gen_str("\t","addl\t", "%ebx", ", ", "%eax"));
        } else if(op=="-"){
            lhs->code.push_back(gen_str("\t","subl\t", "%ebx", ", ", "%eax"));
        } else if(op=="*"){
            lhs->code.push_back(gen_str("\t","imull\t", "%ebx", ", ", "%eax"));
        } else if(op=="/"){
            lhs->code.push_back(gen_str("\t","idivl\t", "%ebx"));
        } else {
            cout << "unknown operation\n";
            exit(1);
        }
        lhs->content = gen_t();
        local_variables[lhs->content] = true;
        local_space+=4;
        stack_loc[lhs->content] = gen_str("-",to_string(local_space),"(%ebp)");
        lhs->code.push_back(gen_str("\t","movl\t","%eax",", ",stack_loc[lhs->content], "\n"));
    }

    void decl_helper(bool global_flag, Node* node){
        if(global_flag) {
            if(node->arr == "") {
                global_variables[node->content] = "4";
            } else {
                global_variables[node->content] = node->arr;
                char_arr_type[node->content] = 1;
            }
            stack_loc[node->content] = node->content;
        } else {
            local_variables[node->content] = true;
            if(node->arr == ""){
                local_space+=4;
            } else {
                local_space+=stoi(node->arr);;
                char_arr_type[node->content] = 2;
            }
            stack_loc[node->content] = gen_str("-",to_string(local_space),"(%ebp)");
        }
    }
%}

%union {
    int int_val;
    float float_val;
    char char_val;
    char *str_val;
    struct Node* node;
}

%token <str_val> ID QUOTED_STRING INT_CONST CHAR_CONST

%token IF ELSE WHILE RETURN PRINTF HEADER
%token INT CHAR
%token EQEQ LE GE LT GT
%token INC_OP DEC_OP
%token OR AND NOT

%left   NOT
%left   OR
%left   AND
%right  LT GT EQEQ NEQ LE GE
%left   PLUS MINUS
%left   MULT DIV
%left   INC_OP DEC_OP

%type<node> oneline lines declaration_list variable_declaration decl_variable
%type<node> expression arithmetic_expression function_call function_call_params constant variable  string_lit
%type<node> condition_statement condition condition_list else_part body
%type<node> function_definition function_parameter_list function_parameter function_parameters print_parameters
%type<node> statement statements assignment_statement return_statement printf_statement while_statement unary_expression

%type<str_val> relop

%start program

%%

program: HEADER lines {
    cout << ".data" << endl;
    for(auto pr: fmt_strings){
        cout << pr.first<<": \t"<<".asciz "<<pr.second<<endl;
    }
    cout << endl;
    cout << ".bss"<<endl;
    for(auto pr: global_variables){
        cout << pr.first <<":\t"<<".space "<< pr.second <<endl;
    }
    cout << endl;
    cout << ".text"<<endl;
    for(auto str: $2->code){
        cout << str << endl;
    }
}

lines: oneline { $$ = $1; }
    | lines oneline {
        $$ = new Node();
        $$->append_codes($1, $2);
    }

oneline:
    variable_declaration ';' { $$ = $1; }
    | function_definition { $$ = $1; }

type_specifier: INT | CHAR

variable_declaration: type_specifier declaration_list { $$ = $2; }

declaration_list:
    declaration_list ',' decl_variable {
        $$ = new Node();
        $$->append_codes($1);
        decl_helper(is_global, $3);
    }
    | decl_variable {
        $$ = new Node();
        decl_helper(is_global, $1);
    }

decl_variable: ID {
        $$ = new Node();
        $$->content = (string)$1;
    }
    | ID '[' INT_CONST ']' {
        $$ = new Node();
        $$->content = (string)$1;
        $$->arr = (string)$3;       // size of char array
    }

variable:
    ID {
        $$ = new Node();
        $$->content = (string)$1;
        $$->arr = "";               // setting arr of int as -1 just to identify
    }
    | ID '[' expression ']' {
        $$ = new Node();
        $$->append_codes($3);
        $$->content = (string)$1;
        $$->arr = $3->content;      // size of char array
    }
    | ID '[' ']' {
        $$ = new Node();
        $$->content = (string)$1;
        $$->arr = "[]";             // only in function calls
    }

function_definition:
    type_specifier ID '(' function_parameters ')' {
        is_global = false;
        int l = ($4->params).size();
        int param_num = 1;
        for(int i = 0; i<l; i++)
        {
            stack_loc[($4->params)[i]] = gen_str(to_string(4*(param_num+1)),"(%ebp)");
            param_num++;
        }
        local_space = 0;
    } '{' statements '}' {
        $$ = new Node();
        ($$->code).push_back(gen_str("\t",".globl ",(string)$2));
        ($$->code).push_back(gen_str((string)$2,":"));

        ($$->code).push_back(gen_str("\t","pushl\t","%ebp"));
        ($$->code).push_back(gen_str("\t","movl\t","%esp",", ","%ebp"));
        ($$->code).push_back(gen_str("\t","subl\t","$",to_string(local_space),", ","%esp", "\n"));

        $$->append_codes($8);
        
        is_global = true;
        local_space = 0;
        local_variables.clear();
        param_char_arrays.clear();
    }

function_parameters: function_parameter_list { $$ = $1; }
                | { $$ = new Node(); }

function_parameter_list:
    function_parameter_list ',' function_parameter {
        $$ = new Node();
        for(auto str: $1->params){
            ($$->params).push_back(str);
        }
        ($$->params).push_back($3->content);

        $$->append_codes($1);
        $$->append_codes($3);
        delete($1); delete($3);
    }
    | function_parameter {
        $$ = new Node();
        ($$->params).push_back($1->content);
        $$->append_codes($1);
        delete($1);
    }

function_parameter: 
    INT ID { 
        $$ = new Node; 
        $$->content = (string)$2; 
    }
    | CHAR ID '[' ']' {
        $$ = new Node;
        $$->content = (string)$2;
        param_char_arrays.insert($$->content);
    }

statements: { $$ = new Node(); }
    | statements statement {
        $$ = new Node();
        $$->append_codes($1);
        $$->append_codes($2);
    }

statement:
    assignment_statement { $$ = $1; }
    | condition_statement { $$ = $1; }
    | while_statement { $$ = $1; }
    | return_statement ';' { $$ = $1; }
    | printf_statement ';' { $$ = $1; }
    | variable_declaration ';' { $$ = $1; }
    | function_call ';' { $$ = $1; }
    | unary_expression ';' { $$ = $1; }

assignment_statement:
    variable '=' expression ';' {
        $$ = new Node();
        $$->append_codes($3);
        $$->append_codes($1);

        string rhs_loc = stack_loc[$3->content];
        if($3->arr!=""){
            string var = $3->content;
            rhs_loc = "%dl";
            if(char_arr_type[var] == 1){
                ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$3->arr], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "leal\t", stack_loc[var], ", ", "%ebx"));
                ($$->code).push_back(gen_str("\t", "addl\t", "%ebx", ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "movb\t", "0(%eax)", ", ", rhs_loc));
            } else if (char_arr_type[var] == 2){
                ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$3->arr], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "addl\t", "%ebp", ", ", "%eax"));
                string loc = stack_loc[$3->content];
                loc = loc.substr(0, loc.length()-6);
                ($$->code).push_back(gen_str("\t", "movb\t", loc, "(%eax)", ", ", rhs_loc));
            } else if (param_char_arrays.find(var)!=param_char_arrays.end()){
                ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$3->arr], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "addl\t", stack_loc[$3->content], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "movb\t", "0(%eax)", ", ", rhs_loc));
            } else {
                ($$->code).push_back(gen_str("WTFFFFFFFFFFFFFFFFFFFFF\n"));
            }
        }
        if($1->arr == ""){
            ($$->code).push_back(gen_str("\t","movl\t",stack_loc[$3->content],", ","%eax"));
            ($$->code).push_back(gen_str("\t","movl\t","%eax",", ",stack_loc[$1->content],"\n"));
        } else {
            string var = $1->content;
            if(char_arr_type[var] == 1){
                ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$1->arr], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "leal\t", stack_loc[var], ", ", "%ebx"));
                ($$->code).push_back(gen_str("\t", "addl\t", "%ebx", ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "movb\t", rhs_loc, ", ", "0(%eax)","\n"));
            } else if (char_arr_type[var] == 2){
                ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$1->arr], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "addl\t", "%ebp", ", ", "%eax"));
                string loc = stack_loc[$1->content];
                loc = loc.substr(0, loc.length()-6);
                ($$->code).push_back(gen_str("\t", "movb\t", rhs_loc, ", ", loc, "(%eax)","\n"));
            } else if (param_char_arrays.find(var)!=param_char_arrays.end()){
                ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$1->arr], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "addl\t", stack_loc[$1->content], ", ", "%eax"));
                ($$->code).push_back(gen_str("\t", "movb\t", rhs_loc, ", ", "0(%eax)","\n"));
            } else {
                ($$->code).push_back(gen_str("WTFFFFFFFFFFFFFFFFFFFFF\n"));
            }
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
    }
    body {
        curr_C.push($3);
    } else_part {
        $$ = new Node();
        $$->append_codes($3);   // condition list code
        ($$->code).push_back(gen_str($3->true_label,":"));
        $$->append_codes($6);   // if body code
        ($$->code).push_back(gen_str("\t", "jmp \t", $3->end_label));  
        $$->append_codes($8);   // else code
        ($$->code).push_back(gen_str($3->end_label, ":"));
    }

else_part:
    ELSE  body {
        $$ = new Node();
        ($$->code).push_back(gen_str(curr_C.top()->false_label, ":"));
        curr_C.pop();
        $$->append_codes($2);
    }
    | {
        $$ = new Node();
        ($$->code).push_back(gen_str(curr_C.top()->false_label, ":"));
        curr_C.pop();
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
        $$->append_codes($1);
        $$->append_codes($3);

        $$->content = gen_t();
        local_variables[$$->content] = true;
        local_space+=4;
        stack_loc[$$->content] = gen_str("-",to_string(local_space),"(%ebp)");

        ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$1->content], ", ", "%eax"));
        ($$->code).push_back(gen_str("\t", "movl\t", stack_loc[$3->content], ", ", "%ebx"));
        ($$->code).push_back(gen_str("\t", "cmpl\t", "%ebx", ", ", "%eax"));
        ($$->code).push_back(gen_str("\t", "movl\t", "%eax",", ",stack_loc[$$->content]));

        $$->relop = (string)$2;
    }

expression:
    constant {
        $$ = new Node();
        $$->content = gen_t();
        stack_loc[$$->content] = gen_str("$",$1->content);
    }
    | variable { $$ = $1; }
    | function_call { $$ = $1; }
    | '(' expression ')' { $$ = $2; }
    | arithmetic_expression { $$ = $1; }

arithmetic_expression:
    expression PLUS expression {
        $$ = new Node();
        gen_expr($$, $1, "+", $3);
        delete($1); delete($3);
    }
    | expression MINUS expression {
        $$ = new Node();
        gen_expr($$, $1, "-", $3);
        delete($1); delete($3);
    }
    | expression MULT expression {
        $$ = new Node();
        gen_expr($$, $1, "*", $3);
        delete($1); delete($3);
    }
    | expression DIV expression {
        $$ = new Node();
        gen_expr($$, $1, "/", $3);
        delete($1); delete($3);
    }

relop: EQEQ { $$ = "=="; }
    | NEQ   { $$ = "!="; }
    | LE    { $$ = "<="; }
    | GE    { $$ = ">="; }
    | LT    { $$ = "<"; }
    | GT    { $$ = ">"; }

body:
    '{' statements '}' { $$ = $2; }
    | statement { $$ = $1; }

while_statement:
    WHILE {
        loop_start = gen_L();
    } '(' condition_list ')' {
        $4->start_label = loop_start;
        $4->true_label = gen_L();
        $4->false_label = gen_L();
        genConditionList($4);
    } body {
        $$ = new Node();
        ($$->code).push_back(gen_str($4->start_label,":"));
        $$->append_codes($4);       // condition list
        ($$->code).push_back(gen_str($4->true_label,":"));
        $$->append_codes($7);       // while body

        ($$->code).push_back(gen_str("\t", "jmp \t",$4->start_label));
        ($$->code).push_back(gen_str($4->false_label, ":"));
    }

return_statement:
    RETURN expression {
        $$ = new Node();
        $$->append_codes($2);
        ($$->code).push_back(gen_str("\n\t","movl\t",stack_loc[$2->content],", ","%eax"));
        ($$->code).push_back(gen_str("\t","leave"));
        ($$->code).push_back(gen_str("\t","ret\n"));
    }
    | RETURN {
        $$ = new Node();
        ($$->code).push_back(gen_str("\n\t","leave"));
        ($$->code).push_back(gen_str("\t","ret\n"));
    }

printf_statement:
    PRINTF '(' string_lit print_parameters ')' {
        $$ = new Node();
        $$->append_codes($3);
        $$->append_codes($4);

        int l = ($4->params).size();
        int param_num = l+1;
        for(int i=l-1;i>=0;i--)
        {
            if(char_arr_type[($4->params)[i]] == 1 || char_arr_type[($4->params)[i]] == 2){
                ($$->code).push_back(gen_str("\t", "leal\t",stack_loc[($4->params)[i]],", ","%ecx"));
                ($$->code).push_back(gen_str("\t","pushl\t","%ecx"));
            } 
            else {
                ($$->code).push_back(gen_str("\t","pushl\t",stack_loc[($4->params)[i]]));
            }
            param_num--;
        }
        param_num = 1;
        ($$->code).push_back(gen_str("\t","pushl\t","$",stack_loc[$3->content]));
        ($$->code).push_back(gen_str("\t","call\tprintf"));
        ($$->code).push_back(gen_str("\t","addl\t","$",to_string(4*(l+1)),", ","%esp", "\n"));
    }

string_lit: QUOTED_STRING {
        $$ = new Node();
        $$->content = gen_t();
        string fmt_str = gen_fmt();
        fmt_strings[fmt_str] = (string)$1;
        stack_loc[$$->content] = fmt_str;
    }

print_parameters:
    ',' expression print_parameters {
        $$ = new Node();
        $$->append_codes($2);
        $$->append_codes($3);
        
        ($$->params).push_back($2->content);
        for(auto str: $3->params){
            ($$->params).push_back(str);
        }
    }
    | { $$ = new Node(); }

function_call:
    ID '(' function_call_params ')' {
        $$ = new Node();
        $$->append_codes($3);
        int l = ($3->params).size();
        int param_num = l;
        for(int i = l-1; i>=0; i--)
        {
            if(char_arr_type[($3->params)[i]] == 1 || char_arr_type[($3->params)[i]] == 2){
                ($$->code).push_back(gen_str("\t", "leal\t",stack_loc[($3->params)[i]],", ","%ecx"));
                ($$->code).push_back(gen_str("\t","pushl\t","%ecx"));
            } 
            else {
                ($$->code).push_back(gen_str("\t","pushl\t",stack_loc[($3->params)[i]]));
            }
            param_num--;
        }
        ($$->code).push_back(gen_str("\t", "call\t", (string)$1));
        ($$->code).push_back(gen_str("\t", "addl\t", "$", to_string(4*l), ", ","%esp"));

        $$->content = gen_t();
        local_variables[$$->content] = true;
        local_space+=4;
        stack_loc[$$->content] = gen_str("-",to_string(local_space),"(%ebp)");
        $$->code.push_back(gen_str("\t","movl\t","%eax",", ",stack_loc[$$->content], "\n"));
    }

function_call_params:
    function_call_params ',' expression {
        $$ = new Node();
        $$->append_codes($1);
        $$->append_codes($3);
        for(auto str: $1->params){
            ($$->params).push_back(str);
        }
        ($$->params).push_back($3->content);
    }
    | expression {
        $$ = new Node();
        $$->append_codes($1);
        ($$->params).push_back($1->content);
    }
    | { $$ = new Node(); }

unary_expression:
    variable INC_OP { $$ = new Node(); }
    | variable DEC_OP { $$ = new Node(); }
    | INC_OP variable { $$ = new Node(); }
    | DEC_OP variable { $$ = new Node(); }

constant:
    INT_CONST { $$ = new Node(); $$->content = (string)$1; }
    | PLUS INT_CONST { $$ = new Node(); string str = "+"; str += (string)$2;  $$->content = str; }
    | MINUS INT_CONST { $$ = new Node(); string str = "-"; str += (string)$2;  $$->content = str; }
    | CHAR_CONST {
        $$ = new Node();
        $$->content = (string)$1;
        if($$->content == "\'\\0\'") {
            $$->content = "0";
        }
    }
    | QUOTED_STRING { $$ = new Node(); $$->content = (string)$1; }

%%

void yyerror(char *s) {
    fprintf(stderr, "syntax error: line %d\n", line_number);
    exit(1);
}

int main() {
    yyparse();
    return 0;
}