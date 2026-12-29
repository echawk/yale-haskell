# YHS-6.5 — Full laziness

- **Status:** done
- **Branch:** ticket/YHS-6.5-full-laziness (on YHS-1.7)
- **Builder:** Claude
- **Date:** 2026-12-29

Added after YHS-6.1's baseline: the four programs furthest behind GHC were, but for one, slow because GHC floats a repeated computation out of a function (checked by building them with `-fno-full-laziness`).

## What changed
- `backend/float-out.mumble` (new, optimizer `float`): see its header for what moves, where to, and what stays. Called from `optimize-top` two passes after foldr is inlined; the passes left tidy up.
- `backend/optimize.mumble`: `primEncodeDouble` and `primEncodeFloat` of constants are constants.
- `bench/compare-nofib`: a column for the most heap in use.

## Decisions
- Expressions that run an action in pure code (`unsafePerformIO` and kin, `runST` once inlined) stay. GHC floats them, and tells programs to switch it off.
- Not inside dictionaries' Inline functions: what is copied into other modules is worked on there.
- A list may be kept that was made again at each call. The heap column is there to see that: no nofib program holds more than 35 MB more.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | A measured gain, nothing much slower | yes | bench/RESULTS.md, same day: 3.07 to 2.77 times GHC -O2; at most 9% slower |
| 2 | Computes as often as GHC | yes | `language/float-out`: counts of evaluations, `ghc -O1`'s |
| 3 | The same results with the pass on and off | yes | metamorphic and fuzz runs, in the review |

`language/sharing-kept`'s expected output is `ghc -O0`'s, so it runs with `--optimizers -float`.

## Known gaps / follow-ups
- A binding that is cheap (a field of an argument) keeps an expression that uses it from leaving; GHC moves the binding too.
- fulsom, parstof: not yet understood.
