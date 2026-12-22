# YHS-2.4 and YHS-2.5 — Random programs against GHC

- **Status:** review
- **Branch:** ticket/YHS-2.4-program-generator (both tickets); compiler fixes on ticket/YHS-2.5a-gcd-zero and ticket/YHS-2.5b-unused-recursion
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `tools/fuzz/`: generator, runner, oracle, reducer, unit tests, README.
- YHS-2.5a, `lib/haskell98/prelude/Prelude.hs`: `gcd 0 0` is 0.
- YHS-2.5b, `src/compiler/backend/optimize.mumble`: `arg-hoistable?`.

## Bugs found
| Ticket | Program | Was | GHC |
|---|---|---|---|
| YHS-2.5a | `print (gcd 0 0)` | `Prelude.gcd: gcd 0 0 is undefined`, exit 1. The Haskell 98 Report's rule; Haskell 2010's and GHC's is 0 | `0` |
| YHS-2.5b | a local recursive function that nothing else calls and that passes an argument on unchanged, `tests/haskell98/language/unused-local-recursion.hs` | `BAD-GENERATED-CODE`, exit 1: with `-O` always, with the optimizer when the function has several equations | compiles |

For 2.5b: an argument that is the same in every call is replaced by its value. With no call from outside there is no value; the argument was dropped all the same, and the body used a variable nothing bound.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 2.4 (1) | Haskell with QuickCheck, or Python | Python | QuickCheck does not come with GHC: no package to install |
| 2.4 (2) | The v1 generator, and more: classes, records, strictness, comprehensions, `do` | yes | `tools/fuzz/generate.py` |
| 2.4 (3) | Same seed, same bytes | yes | `test_same_seed_same_programs`, in processes with other hash seeds |
| 2.4 (4) | 100 of 100 compile under GHC | nearly | seeds 102, 103, 104: 100 of 100 each; 5 of the 1,408 below were rejected |
| 2.4 (5) | README | yes | `tools/fuzz/README.md` |
| 2.5 (1) | GHC `-O0` against every configuration | yes | `oracle.py`, with the runner of YHS-1.4 |
| 2.5 (2) | Discrepancies saved | yes | `build/fuzz/SEED/INDEX/` |
| 2.5 (3) | Greedy reducer | yes | seed A1, program 32: 13 lines; it runs for at most 150 s |
| 2.5 (4) | 1,000 programs with a report | yes | below |
| 2.5 (5) | Each discrepancy has a ticket | yes | 2.5a, 2.5b |

## How I tested
```sh
python3 -B tools/fuzz/test_fuzz.py                                       # OK
tools/fuzz/run --seed B1 --count 400 -j 1 --limit 420 --no-reduce        # and B2, B3, B4 beside it
```
```text
seed B1: 368 programs, 4 configurations, 0 discrepancies, 0 rejected by GHC (435 s)
seed B2: 352 programs, 4 configurations, 0 discrepancies, 1 rejected by GHC (431 s)
seed B3: 352 programs, 4 configurations, 0 discrepancies, 0 rejected by GHC (425 s)
seed B4: 336 programs, 4 configurations, 0 discrepancies, 4 rejected by GHC (422 s)
```
After both fixes, that is 1,403 programs compared and no difference.

## Environment notes
GHC 9.4.7, not 9.14.1; the programs use Haskell 2010 and GHC's Prelude. About 3 programs a second on 4 cores.

## Deviations from the roadmap
- Prepared before GATE-1, as the owner asked for progress.
- Two tickets on one branch: the runner is how the generator was tested.

## North-star hooks
Runs are reproducible from the seed; a discrepancy is saved with its seed and configuration.

## Known gaps / follow-ups
- Three of the five rejected programs came from a list comprehension whose head ends in guards; fixed after the run. The others are left: one is a name used twice.
- YHS-2.6 (CI): the runners would need GHC, which GitHub's Ubuntu image has.
