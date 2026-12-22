# YHS-0.9b — Parallel runs corrupt the unit cache

- **Status:** review
- **Branch:** ticket/YHS-0.9b-unit-cache-race
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `src/compiler/csys/unit-cache.mumble`: every compilation of a cached unit has a stamp; `<unit>.fasl.imports` records the unit's own and those of its imports, and a unit is valid only if they agree. The file is removed before a unit is compiled and written last. A process that finds a unit locked waits for its writer and loads the result.
- `src/compiler/csys/compiler-driver.mumble`: calls it.
- `tests/run-tests`: three probes.

## Cause
`tests/haskell98/lib/time.hs` died of a memory fault after a cold `-j 2` run, on every later run with that cache, and passed with a fresh one. Two processes needed the same library. One held its lock and wrote it; the other compiled it in core meanwhile, then compiled the units that import it against its own version and wrote *those*. The two versions number their generated constants differently, so code at safety 0 used the wrong one. The dates looked right.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Reproduced on `ng` | yes | 27 library tests at 4 at once from a cold cache, then each alone: `BAD tests/haskell98/lib/time.hs` on d8f9098, none on the branch |
| 2 | A cache filled in parallel is consistent | yes | 581 units after `tests/run-tests -j 4 tests/haskell98/{lib,ffi,th,system,parallel}`: 0 imports whose stamp is not the imported unit's |
| 3 | Regression tests | yes | the three `unit cache:` probes fail on d8f9098 and pass here |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98/{lib,ffi,th,system,parallel}   # 310 passed, 1 failed: system/directory.hs, which cannot pass as root
```
Filling the cold cache takes as long as before (67 s against 63 s).

## Environment notes
Linux x86-64, SBCL 2.6.10, 4 cores.

## Deviations from the roadmap
A new ticket, not in the roadmap: a reviewer adds it.

## North-star hooks
Parallel package builds and the Agda run use the same cache. Memory faults seen there after parallel builds may have had this cause; worth a re-run with an empty cache before YHS-2.2.

## Known gaps / follow-ups
- A process that hangs while it compiles a unit makes others wait up to 10 minutes (`*unit-lock-stale-seconds*`).
