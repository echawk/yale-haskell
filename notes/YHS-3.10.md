# YHS-3.10 — Evaluation order: record patterns, and Strict's patterns

- **Status:** done
- **Branch:** ticket/YHS-3.10-evaluation-order
- **Builder:** Claude
- **Date:** 2026-12-23

## What changed
- `prec/scope.mumble`, `cfn/pattern.mumble`: `C {f2 = p, f1 = q}` matches `f2` first, as the Report's 3.17.2 says (left to right) and GHC does.  The pattern keeps the written order (`pcon-order`); its arguments stay in the constructor's.
- `parser/decl-parser.mumble`'s `strict-patterns`, `parser/exp-parser.mumble`: under `Strict` the patterns of `do`, comprehensions, `case`, `\case`, `\cases` and pattern guards are banged too.  `~p` there only undoes the bang: `~x` is lazy, `~(a, b)` is matched at once, `~(~(a, b))` is lazy.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | GHC's T246 and T11193 pass | yes | `tools/conformance/ghc_testsuite.py` |
| 2 | The same order as GHC | yes | `language/record-pattern-order`, `strict-do`, `strict-lazy-patterns`: GHC 9.4.7's output; 14 lines of the first and 6 of the second were wrong |
| 3 | No other test newly fails | yes | doc/harness/baselines.md |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98
tools/conformance/ghc_testsuite.py -v -j 4 -t 60
```

## Deviations from the roadmap
The ticket is new.

## Known gaps / follow-ups
None known.
