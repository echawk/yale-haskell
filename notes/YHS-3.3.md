# YHS-3.3 — Missing primitive operations and base modules (with YHS-3.4, syntax and deriving)

- **Status:** review
- **Branch:** ticket/YHS-3.3-missing-names, ticket/YHS-3.4-syntax-deriving
- **Builder:** Claude
- **Date:** 2026-12-23

## What changed
- `lib/haskell98/GHC/PrimOpsNum.hs`, `PrimOpsConc.hs`: new, some 400 primitive operations; `PrimOpsTyped.hs`, `PrimOps.hi`, `src/base/primops-runtime.lisp`: unaligned access, compare-and-swap, atomics on addresses; `shrinkArray#` shrinks; arrays of `Char` hold characters (they held wrong bytes).
- New modules: GHC.Num.Integer, GHC.Num.Natural, GHC.Prim.Exception, GHC.Exception.Type, GHC.Magic, GHC.Enum, GHC.Classes, GHC.OldList, Data.STRef.Lazy.  `showHFloat`, `showBin`, `bitReverse8` to `64`, `word2Double`.
- Parser: `\cases`, or-patterns without parentheses in alternatives, n+k patterns with NPlusKPatterns, infix type variables, `DoRec`, `rec` with Arrows.
- Deriving: Show and Read of operator constructors in prefix form, records with them, MagicHash names; `lex` takes names that start with `_`; `deriving newtype instance` and `deriving anyclass instance` use the strategy named.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | PASS count rises | yes | 599 to 657 with these two alone |
| 2 | No other count falls | yes | no test newly fails in the last run (`doc/harness/baselines.md`) |
| 3 | Regression tests | yes | `lib/ghc-primops-memory`, `modules/ghc-base-parts`, `syntax/lambda-cases-infix-tyvar`, `syntax/or-patterns-alternatives`, `language/derived-show-read-operators` |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98
tools/conformance/ghc_testsuite.py -v -j 4 -t 60
```
Expected outputs are GHC 9.4.7's, except `or-patterns-alternatives`: GHC 9.4 has no or-patterns, so its output follows the User Guide's rules, by hand.

## Deviations from the roadmap
None.

## Known gaps / follow-ups
- Importing GHC.Exts compiles more the first time: 49 s against 38 s with an empty unit cache, 0.82 s against 0.69 s after.
- tools/gen/gen-intword.py no longer makes the checked-in Data.Word (it did not before either); `bitReverse` was added by hand.
