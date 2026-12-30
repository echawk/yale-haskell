# YHS-1.9 — the parts of the compiler that no test reaches

- **Status:** done
- **Branch:** ticket/YHS-1.9-coverage (on YHS-3.27)
- **Builder:** Claude
- **Date:** 2026-12-30

## The tool

`tools/coverage/run` builds an executable in which the first call of every function of `src/compiler` is written down, runs the tests with it and lists, file by file, the functions that nothing called. The 1,144 tests called 3,151 of 3,576. The walkers' methods and macros are not counted.

What was left was of three kinds: the old back end's code generator (`--backend flic`, which only the metamorphic tests use), functions that nothing calls at all, and error messages, about 100 of them.

## Messages

`tests/messages/run-tests` has 145 small programs, most of them wrong, each with all that the compiler prints for it. `scripts/check.sh` runs it. Which programs are wrong was checked with GHC 9.4.7 (`-XHaskell98` and each program's own extensions). Writing them showed:

- The compiler crashed or did not end: a string's gap at the end of the file (stack overflow); an implicit parameter bound for several guards (a Lisp type error); instance contexts that ask for ever larger types, `instance C [[a]] => C [a]`.
- It accepted what is wrong: a class as a function's argument (`f :: Eq -> Int`); an instance of a two-parameter class at one type; an export that is not in scope, which was a warning, and found one in our GHC.List.
- It printed an error, ran the program and ended with status 0: deriving a class that cannot be derived, or twice; a fixity declaration for an operator not defined, or in an instance; `1 * -2`; a superclass at another variable.
- It rejected what is right: a datatype context under `--haskell2010` (the 2010 Report has them, 4.2.1; the test that said otherwise is corrected), and `T(A, A)` in an export list, for which GHC warns.
- It said it badly: no place (method defined twice, a module that imports itself, `#error`); the same error twice or three times; a type called T printed as `#t`, a constructor as `;A`; dictionary types for a missing constraint in an instance's context; the grammar's names (`simple`, `constrs`, `rhs of valdef`).

## Removed

28 functions that nothing called.
