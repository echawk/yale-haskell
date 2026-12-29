# YHS-3.17 — GHC's tests: defaults by class, main by name, GADT equalities, lazy ST

- **Status:** done
- **Branch:** ticket/YHS-3.17-named-defaults (on YHS-3.6)
- **Builder:** Claude
- **Date:** 2026-12-29

The next causes of the list in doc/plans/CONFORMANCE.md, those that real programs can meet first, but for NamedDefaults, which stood for the most tests.

## What changed
- **NamedDefaults** (`type/default.mumble`): `default C (T, ..)` is exported by `default C`, comes with any import of the module, and counts for a variable by its superclasses too; type constructors (`default Foldable ([], Maybe)`); lists that disagree leave the type ambiguous. A module without value definitions is type-checked too, for its defaults.
- **`--main-is`** (`-main-is`): a module, a function, or both. What Main exports as `main` is the program, also when it is another module's.
- **GADTs** (`type/existentials.mumble`): two rigid variables that the matches around make equal unify; a variable refined by a constructor inside another's pattern; a class wanted at a type that only the match gives.
- **Lambdas given for a polytype** (`use-expected-argument-types`, `type/polytypes.mumble`): their arguments have the polytype's rigid variables as types from the start, so `gmapT (\ (x :: b) -> case eqT :: Maybe (b :~: Integer) of ..)` compiles. A pattern signature's type variable no longer leaks out of its lambda or alternative.
- **mdo** has the smallest recursive groups, as GHC's.
- **Associated types** among the methods in `C(m, F)`, and in an instance of a class known only as `M.C`.
- **Control.Monad.ST.Lazy** is lazy: it was the strict monad under another name, so a program that takes part of an endless computation never ended. It has `STArray`.
- **Dictionaries:** a missing method of a one-method class failed when the dictionary was passed; it fails when called.
- **Derived instances:** `==` and `<=` of a type without constructors don't evaluate their arguments; `Show` writes an operator declared with GADT syntax infix if it has a fixity.
- **Exceptions:** `minBound` by -1 is `Overflow`, for Int and Int8 to Int64 (those raised an ErrorCall, Int wrapped); the text of a failed match, a missing field or method ends with a newline as base's does.
- **Numbers:** `shiftL` and `shiftR` by a negative count are Overflow (a constant count is checked while compiling and costs nothing); a pattern `-2` is `negate 2` for a type whose `negate` is its own; `acosh` and `atanh` of a Complex are computed as base does (the Report's formula gives NaN at -1).
- **`realToFrac`** between Float and Double is the conversion, not a trip through Rational (`optimize-rational-to-double`), so infinities stay infinities, as with GHC -O (`primRealToFrac` marks it: a program's own `fromRational . toRational` still goes through the Rational, which T9810 can see; lib/float-specials now expects GHC -O's output); 600,000 of them took 0.43 s and take 0.18 s.
- **Threads** that need each other's values find the `<<loop>>` (`await-thunk`, `src/base/parallel-runtime.lisp`): conc034 hung, in one run of ten or in all, by the machine's timing.
- `GHC.Base` has `minInt`, `maxInt`.

## Tests
`language/`: named-defaults, derived-empty-infix, mdo-segments, gadt-equal-indices, polytype-lambda-argument; `modules/`: named-defaults-import, main-reexported, main-is-option, assoc-types-qualified; `lib/`: exception-texts, lazy-st-demand, numeric-edges, threads-wait-loop; `errors/`: named-defaults-conflict. Outputs are GHC 9.4.7's, except the NamedDefaults ones, which that version has not: they follow the User's Guide, and GHC's own tests for it pass.

## Known gaps / follow-ups
- A one-method class whose method is not a function (`def :: a`) still evaluates it when the dictionary is passed. Its dictionary would need a cell.
- T21973b: `def @(Share a)` with `Share a ~ a` from a superclass stops the compiler with an internal error.
- TransformListComp; or-patterns with view patterns inside.
