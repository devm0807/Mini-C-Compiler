a.exe: y.tab.c lex.yy.c
	g++ -O3 lex.yy.c y.tab.c
	@echo "Run the program as ./a.exe <input.txt"

y.tab.c: CS22B007.y 
	bison -dy -v CS22B007.y

lex.yy.c: CS22B007.l y.tab.h
	flex CS22B007.l

clean:
	@rm lex.yy.c y.tab.h y.tab.c a.exe