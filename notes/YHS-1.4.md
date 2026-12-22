# YHS-1.4 — Metamorphic runner

- **Status:** review
- **Branch:** ticket/YHS-1.4-metamorphic-runner
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `tools/conformance/metamorphic.py`: runs tests under the default pipeline, `-O`, `--backend flic` and `-g none`, compares exit status and output with the test's, and names the pass behind a mismatch.
- `tools/conformance/test_metamorphic.py`: its unit tests.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | `metamorphic.py [-j N] [PATH...]` | yes | its docstring |
| 2 | Writes `results.tsv` | yes | `build/conformance/metamorphic/results.tsv` |
| 3 | Mismatch list recorded, count in the ratchet | partly | smoke, language, prelude and syntax: `529 tests, 4 configurations: 2116 ok; 0 tests with a mismatch (704 s)`. `lib`, `th`, `ffi`, `system` not run yet. The ratchet reads build logs only and would need this run each time, so the count is not in it: any mismatch fails the runner itself |
| 4 | `scripts/check.sh` runs it time-boxed | no | left to YHS-1.6, which decides what `check.sh` may cost |
| 5 | Unit test of the comparison | yes | `test_metamorphic.py` |

## How I tested
```sh
python3 -B tools/conformance/test_metamorphic.py
tools/conformance/metamorphic.py -j 2 tests/haskell98/{smoke,language,prelude,syntax}
```

## Environment notes
SBCL 2.6.10, Linux x86-64.

## Deviations from the roadmap
Prepared before GATE-0, as the owner asked for progress.

## North-star hooks
Every pass is switched off by name; the unit test checks the runner's list of names against the compiler's.

## Known gaps / follow-ups
- Criterion 4, and the test areas not run.
