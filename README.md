# CS3300 Compiler Design Assignments (July - Nov 2024)

This repository contains the assignments for the Compiler Design course (CS3300) for the July-November 2024 semester, taught by Prof. Rupesh Nasre.

Each assignment covers important concepts in compiler design including lexical analysis, parsing, intermediate code generation, optimization, and code generation, leading to a final, functional Mini-C compiler.

---

## 📖 Assignment Overviews

### Assignment 1: Lexical Analysis and Parsing

- Create a lexer and parser for a C-like language supporting:
  - Functions (including `main`), declarations, and expressions (`+`, `-`, `*`, `/`, `**`)
  - Conditionals (`if`, `if-else`), loops (`while`, `for`), and return statements
  - Types: `int`, `char`, `float`, and 1D/2D arrays
  - Semantic error detection for disallowed or invalid constructs
- Report first syntax error line if any invalid code.

### Assignment 2: Three-Address Code (TAC) Generation

- Generate TAC from a C-like input program with constructs:
  - Variables, expressions, control flow (`if`, `if-else`, `while`, `for`)
  - Support for strings, function calls, and type checking
- Ensure TAC represents the program flow precisely using temporaries and labels.

### Assignment 3: MiniC to x86 Assembly Translation

- Translate MiniC programs (a subset of C) to 32-bit x86 assembly using Flex/Bison
- Support explicit stack frame management, function calls, control flow, and expressions
- Generate semantically equivalent assembly producing identical output as original MiniC.
- Manage local/global variables, labels, and calling conventions carefully.

### Assignment 4: TAC Optimization and Live Variable Analysis

- Implement live variable analysis to detect and remove redundant assignments in TAC
- Recursively eliminate unnecessary computations without changing program correctness
- Answer queries on which variables are live at specified lines in the optimized TAC

---

