a.out: y.tab.c lex.yy.c
	g++ -w -O3 lex.yy.c y.tab.c -o a.out

y.tab.c: a4.y 
	bison -dy a4.y

lex.yy.c: a4.l y.tab.h
	flex a4.l

clean:
	@rm lex.yy.c y.tab.h y.tab.c a.out y.output