# YHS-0.3 — `scripts/check.sh`

- **Status:** review
- **Branch:** ticket/YHS-0.3-check-script
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `scripts/check.sh`: new. Stages shellcheck, build, haskell98, haskell-1.2, embed, liquid; `--quick`, `--skip STAGE`, `-j`, `-t`. Logs in `build/check/`, failures shown, one summary line per stage.
- `.github/workflows/ci.yml`: one `Check` step calls it, in place of `Build`, `Test` and `Show test failures in detail`.
- `tests/run-tests`: leaves out `tests/haskell98/liquid` with a `SKIPPED:` line when there is no Z3. Shellcheck clean.
- `Makefile`: `make test TESTFLAGS="..."`.
- `bench/run-bench`, `tools/conformance/kics2/{repl,setup}.sh`, `tools/gen/gen-errno.sh`, `tools/microcabal/hackage-survey.sh`: small shellcheck fixes with the same behaviour, or a justified `disable` naming this ticket.
- `README.md`, `tests/README.md`: the script and the Z3 skip.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | One script runs all the stages plus shellcheck | yes | `notes/YHS-0.3/full-run.txt` |
| 2 | Liquid tests skip with a message without z3 | yes | With `YALE_LIQUID_Z3=/nonexistent`: `SKIPPED: 14 tests in tests/haskell98/liquid: Z3 not found (...)`; stage line `pass  liquid  3s  SKIPPED: Z3 not found; the solver tests did not run; OK: 0 failures (60 unit checks)`. The parser and unit tests still run |
| 3 | Non-zero exit on any failure, summary line per stage | yes | Unbalanced form appended to `globals.mumble`: `FAIL  build`, then `skip  haskell98  -  the build failed` (also haskell-1.2 and embed), `check: FAILED`. An unquoted `$1` in a new script: `FAIL  shellcheck ... exit status 123`, rc 1. Bad arguments: rc 2 |
| 4 | `--quick` runs only smoke and the ratchet | yes, the ratchet comes with YHS-0.4 | `pass  build`, `pass  haskell98  3s  6 passed`; it runs `make` because the tests need it |
| 5 | CI calls it | yes, not run | The workflow parses as YAML; it has not run on GitHub |
| 6 | Shellcheck clean | yes | stage `shellcheck` passes on all 17 scripts (shellcheck 0.9.0) |

## How I tested
```sh
. /home/claude/env.sh YHS-0.3-cold       # an empty unit cache
scripts/check.sh -j 3 -t 300
```
```text
pass  shellcheck      1s
pass  build           0s
FAIL  haskell98     556s  exit status 2; 923 passed, 2 failed, 0 expected failures, 0 unexpected passes; see build/check/haskell98.log
pass  haskell-1.2    13s  20 passed, 0 failed, 0 expected failures, 0 unexpected passes
pass  embed          21s  2 passed, 0 failed
FAIL  liquid         22s  exit status 2; see build/check/liquid.log
check: FAILED
```
None of the three failures comes from this ticket:
- `system/directory.hs`: the tests ran as root, which may write read-only files.
- `th/type-splices.hs`: the unit-cache race below. Alone with an empty cache it passes (`5 passed, 0 failed`).
- `fq/pos/bool03.fq`: Z3 4.8.12 rejects `(<= Bool Bool)`, which we send for `bx <= v` at sort `bool`. The owner's Z3 5.3.3 accepted it on 2026-11-12.

So `scripts/check.sh` has not yet exited 0 as a whole. `--quick` has, and so has `--skip haskell98 --skip embed` without Z3.

## Unit-cache race (found here, not fixed)
After the cold `-j 3` run, `th/type-splices.hs` fails **every time** with that cache, also alone:
`The function MUMBLE-USER::|Language.Haskell.TH.Syntax:default-gmapT@spec65811/OPT| is undefined.`
In the cache, `TH/YaleSplice.fasl` calls `...default-gmapT@spec65811/OPT`, but no `TH/Syntax-part*.fasl` defines it: their numbers start at spec68270. `YaleSplice.fasl` was written at 02:36:10, before `Syntax.fasl` (02:36:14). The likely course, inferred from the names and times: two processes compiled `Syntax`; the one without its lock kept its own compilation in memory, then cached `YaleSplice`, which refers to that compilation's specialization numbers. Locks are per unit (`unit-cache.mumble`), so nothing ties a cached unit to the cached version of its imports. The cache is kept in `/home/claude/cache/YHS-0.3-cold` on the build machine. It could also explain the `lib/time.hs` crash.

## Environment notes
SBCL 2.6.10, Z3 4.8.12, 4 cores shared with other builders. CI run 48252362817 (before this change): ubuntu 7 min 34 s, macos 15 min 0 s.

## CI time and cost
- No matrix entry or scheduled job is added. Every stage runs on at least one system; only the build and the main suite run on both.
- Added per run, from the times here: Ubuntu about 1 min (haskell-1.2, embed), macOS about 1 to 2 min (liquid).
- Saved: a failing run no longer runs the whole suite a second time to show details (7 to 14 min).
- Not taken: `-j 3`, which would more than repay the addition, because of the race above. Once that is fixed, add `-j 3` to the `Check` step.
- Ubuntu passes `--skip liquid` because of `bool03`: apt's Z3 is 4.8.12.

## Deviations from the roadmap
- `make test` is run on `tests/haskell98` only (`TESTFLAGS`), or it would repeat the Haskell 1.2 tests when that image exists.
- The skip of `tests/haskell98/liquid` is new. Without Z3 the tests that must be rejected passed for the wrong reason (exit status 1).

## North-star hooks
None affected.

## Known gaps / follow-ups
- The unit-cache race above (suggested ticket: tie a cached unit to its imports' versions).
- `bool03` with Z3 4.8 (suggested ticket: encode `<=` on Bool in `src/liquid/`, or state a minimum Z3 version).
- `tools/bound` ends with `exit($st >> 8)`, so a command killed by a signal looks like success. check.sh only puts it around `make`, which reports a signal as status 2.
- A newer shellcheck may know new findings; Linux CI has the version of the runner image.
- The `kics2` changes were checked in isolation (same string for the same directories); the KiCS2 scripts need a macOS distribution and were not run.

## Questions for the reviewer
- Is skipping haskell-1.2 and embed on macOS in CI acceptable? Dropping the two `--skip` flags runs everything there.
