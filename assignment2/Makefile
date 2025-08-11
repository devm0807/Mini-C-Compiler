a.out: y.tab.c lex.yy.c
	g++ -w -O3 lex.yy.c y.tab.c

y.tab.c: a2.y 
	bison -dy a2.y

lex.yy.c: a2.l y.tab.h
	flex a2.l

clean:
	@rm lex.yy.c y.tab.h y.tab.c a.out