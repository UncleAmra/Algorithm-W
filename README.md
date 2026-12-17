# Algorithm W for mini-ML

Homework 4 for Compiler (337883): type inference for mini-ML with Algorithm W and
destructive unification, written in OCaml.

```
.
├── src/hw4.ml           solution
├── test/test_hw4.ml     tests from the homework sheet
├── docs/                assignment and lecture slides
└── SOLUTIONS.md         explanation of each question
```

## Running the tests

With dune:

```
dune test
```

With only the OCaml compiler:

```
ocamlc -I src src/hw4.ml test/test_hw4.ml -o test_hw4.exe
./test_hw4.exe
```

The tests were run with OCaml 5.2.0.
