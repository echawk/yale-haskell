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
- **mdo** has the smallest recursive groups, as GHC's.
- **Associated types** among the methods in `C(m, F)`, and in an instance of a class known only as `M.C`.
- **Control.Monad.ST.Lazy** is lazy: it was the strict monad under another name, so a program that takes part of an endless computation never ended. It has `STArray`.
- **Dictionaries:** a missing method of a one-method class failed when the dictionary was passed; it fails when called.
- **Derived instances:** `==` and `<=` of a type without constructors don't evaluate their arguments; `Show` writes an operator declared with GADT syntax infix if it has a fixity.
- **Exceptions:** `minBound` by -1 is `Overflow`, for Int and Int8 to Int64 (those raised an ErrorCall, Int wrapped); the text of a failed match, a missing field or method ends with a newline as base's does.
- `GHC.Base` has `minInt`, `maxInt`.

## Tests
`language/`: named-defaults, derived-empty-infix, mdo-segments, gadt-equal-indices; `modules/`: named-defaults-import, main-reexported, main-is-option, assoc-types-qualified; `lib/`: exception-texts, lazy-st-demand; `errors/`: named-defaults-conflict. Outputs are GHC 9.4.7's, except the NamedDefaults ones, which that version has not: they follow the User's Guide, and GHC's own tests for it pass.

## Known gaps / follow-ups
- A one-method class whose method is not a function (`def :: a`) still evaluates it when the dictionary is passed. Its dictionary would need a cell.
- conc034 (two threads that wait for each other's value) hangs once in about ten runs.
- T21973b: `def @(Share a)` with `Share a ~ a` from a superclass stops the compiler with an internal error.
- TransformListComp; or-patterns with view patterns inside.
