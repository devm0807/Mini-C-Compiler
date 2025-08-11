a.out: y.tab.c lex.yy.c
	g++ -w -O3 lex.yy.c y.tab.c -o a.out

y.tab.c: a3.y 
	bison -dy a3.y

lex.yy.c: a3.l y.tab.h
	flex a3.l

clean:
	@rm lex.yy.c y.tab.h y.tab.c a.out y.output