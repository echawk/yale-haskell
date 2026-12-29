# YHS-3.25 — Template Haskell looks at the module's own fields and methods

- **Status:** done
- **Branch:** ticket/YHS-3.25-reify-own (on YHS-3.24)
- **Builder:** Claude
- **Date:** 2026-12-29

- `reify` at a field, or at a class's method, of the module whose splice runs describes it from the declaration (`reify-same-module` in `th/reify.mumble`): `VarI` with the function from the record, `ClassOpI` with the class. A method of another module is a `ClassOpI` too; it was a `VarI`.
- A module's splices run in the order of its text. The expressions' ran before the declarations', so `''R` or `reify ''R` in `main` did not see an `R` that a declaration splice above it had made.
- `deriving (Semigroup, Monoid) via Sum Int`: the type after `via` need not be in parentheses.

Test: `th/reify-own-names`, against GHC. GHC's testsuite: overloadedrecfldsrun04, T19819.
