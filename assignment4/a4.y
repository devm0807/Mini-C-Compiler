%{
    #include <iostream>
    #include <string.h>
    #include <stdlib.h>
    #include <fstream>
    #include <bits/stdc++.h>
    using namespace std;
    void yyerror(char *);
    int yylex(void);
    extern char *yytext;
    extern FILE* yyin;
    int line_number = 1;
    struct Block {
        string type = "";
        int line;
        set<string> def;
        set<string> use;
        string label;
        Block(string t = "", int l = 0){
            type = t;
            line = l;
        }
        set<string> IN;
        set<string> OUT;
        set<Block*> next;
    };
    struct Node{
        set<string> vars;
    };
    map<int, Block*> block_at_line;
    map<string, int> line_of_label;
    vector<Block*> blocks;
    vector<int> queries;
    set<int> deleted;
%}

%union {
    struct Node* node;
    char* str_val;
    int int_val;
}

%token EQEQ NEQ LT LE GT GE
%token IF GOTO
%token PRINT READ

%token<str_val> ID
%token<int_val> INT_LIT
%type<node> expression

%start program

%%

program: tac_line_star

tac_line_star: 
        | tac_line_star tac_line

tac_line: assignment_statement
        | unary_assignment_statement
        | conditional_jump
        | unconditional_jump
        | label_definition
        | io_statement

assignment_statement: ID '=' expression {
    Block* block = new Block("assignment", line_number);
    block->def.insert((string)$1);
    for(auto str: $3->vars){
        block->use.insert(str);
    }
    block_at_line[line_number++] = block;
    blocks.push_back(block);
}

expression: ID op ID { 
            $$ = new Node();
            $$->vars.insert((string)$1);
            $$->vars.insert((string)$3);
        }
        | ID op INT_LIT { 
            $$ = new Node();
            $$->vars.insert((string)$1); 
        }
        | INT_LIT op ID { 
            $$ = new Node();
            $$->vars.insert((string)$3);
        }
        | INT_LIT op INT_LIT { $$ = new Node(); }
        | ID { 
            $$ = new Node();
            $$->vars.insert((string)$1);
        }
        | INT_LIT { $$ = new Node(); }

op: '+' 
    | '-'
    | '*'
    | '/'

unary_assignment_statement: ID '=' unary_operator ID { 
    Block* block = new Block("unary_assignment", line_number);
    block->def.insert((string)$1);
    block->use.insert((string)$4);
    block_at_line[line_number++] = block;
    blocks.push_back(block);
}

unary_operator: '-'
                | '!'

conditional_jump: IF ID comparison_operator ID GOTO ID {
    Block* block = new Block("conditional_jump", line_number);
    block->use.insert((string)$2);
    block->use.insert((string)$4);
    block->label = (string)$6;
    block_at_line[line_number++] = block;
    blocks.push_back(block);
}

comparison_operator: EQEQ
                    | NEQ
                    | LT
                    | LE
                    | GT
                    | GE

unconditional_jump: GOTO ID {
    Block* block = new Block("unconditional_jump", line_number);
    block->label = (string)$2;
    block_at_line[line_number++] = block;
    blocks.push_back(block);
}

label_definition: ID ':' {
    Block* block = new Block("label", line_number);
    line_of_label[(string)$1] = line_number;
    block_at_line[line_number++] = block;
    blocks.push_back(block);
}

io_statement: PRINT ID {
                Block* block = new Block("print", line_number);
                block->use.insert((string)$2);
                block_at_line[line_number++] = block;
                blocks.push_back(block);
            }
            | READ ID {
                Block* block = new Block("read", line_number);
                block->def.insert((string)$2);
                block_at_line[line_number++] = block;
                blocks.push_back(block);
            }

%%

void yyerror(char *s) {
    fprintf(stderr, "syntax error: line %d\n", line_number);
    exit(1);
}

int main(int argc, char* argv[]) {

    yyin = fopen(argv[1], "r");
    yyparse();

    string query_filename = argv[2];
    ifstream query_file(query_filename);
    int query;
    while(query_file >> query){
        queries.push_back(query);
    }
    query_file.close();

      
    // add edges to the graph
    for(auto &block: blocks){
        if(block->type=="deleted")
            continue;
        block->next.clear();
        if(block->type=="conditional_jump") {
            block->next.insert(block_at_line[block->line + 1]);
            block->next.insert(block_at_line[line_of_label[block->label]]);
        }
        else if(block->type=="unconditional_jump") {
            block->next.insert(block_at_line[line_of_label[block->label]]);
        }
        else {
            block->next.insert(block_at_line[block->line + 1]);
        }
        block->IN.clear();
        block->OUT.clear();
        for(auto var: block->use){
            block->IN.insert(var);
        }
    }

    int flag = 1;
    while(flag)
    {
        flag = 0;
        for(auto &block: blocks){
            if(block->type == "deleted")
                continue;
            // update IN set
            for(auto var: block->OUT){
                if(block->def.find(var)==block->def.end()){
                    if(block->IN.find(var)==block->IN.end()){
                        block->IN.insert(var);
                        flag = 1;
                    }
                }
            }
            // update OUT set
            for(auto &successor: block->next){
                if(successor==NULL)
                    continue;
                for(auto var: successor->IN){
                    if(block->OUT.find(var)==block->OUT.end()){
                        block->OUT.insert(var);
                        flag = 1;
                    }
                }
            }
        }
    }
   
    string out_path = argv[2];
    size_t pos = out_path.find_last_of("/\\"); 
    string output_filename = (pos == std::string::npos) ? out_path : out_path.substr(pos + 1);
    ofstream ofile(output_filename);
    for(auto q: queries){
        for(auto var: block_at_line[q]->OUT){
            ofile << var << " ";
        }
        if((block_at_line[q]->OUT).empty()){
            ofile << " ";
        }
        ofile << endl;
    }
    ofile.close();

    return 0;
}