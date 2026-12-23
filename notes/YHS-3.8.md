# YHS-3.8 — A type with one constructor of one lazy field is a value of its own

- **Status:** done
- **Branch:** ticket/YHS-3.8-one-field-types
- **Builder:** Claude
- **Date:** 2026-12-23

## What changed
`data B a = B a` was represented by its field.  Evaluating `B e` then evaluated `e`, so `evaluate (B undefined)`, `B undefined `seq` ()` and `case xs of (!b : _)` failed, and a field was computed before it was wanted.
- `backend/codegen.mumble`: such a value is a cell like `Just`'s, `(0 . field)`.  `field-is-value?` says when the field still serves as the value: a strict field, `IOResult` (the runtime's Lisp code returns an action's result itself) and PreludeArray's `Box` (an array and a mutable array share their vector).  Newtypes are erased earlier, as before.
- `tdecl/alg-syn.mumble`: the only field of a type is strict when its type is unlifted (`data ByteArray = ByteArray ByteArray#`), so these types stay as cheap as they were.
- `lib/haskell98`: the one field of `Handle`, `IOError`, `Regex`, `SomeException`, `SomeTypeRep` and `IOErrorType` is strict.  They wrap a value of the runtime's, and are represented as before.
- `tests/run-tests`: the check that safe mode finds a thunk taken apart used the old representation; it uses a strict field now.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | `evaluate (B undefined)` succeeds, and the like | yes | `language/one-field-types`: GHC 9.4.7's output; 8 of its 27 lines were wrong |
| 2 | The runtime's Lisp code still agrees | yes | full suite, also in safe mode for the new test |
| 3 | No slower | see below | |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98
tools/conformance/ghc_testsuite.py -v -j 4 -t 60
```
bench's tree, interp, ioloop, queens and wheel run in the same time and allocate the same.  A program that only builds and takes apart one-field values in loops allocates twice as much and takes 30% longer: that is the cell.  A strict field or a newtype avoids it.

## Deviations from the roadmap
None.

## Known gaps / follow-ups
- T246: a record pattern's fields are matched in the declaration's order, not the pattern's.
