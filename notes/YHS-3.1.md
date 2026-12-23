# YHS-3.1 — GHC-testsuite baseline and categories (with YHS-3.2, the triage)

- **Status:** review
- **Branch:** ticket/YHS-3.1-ghc-testsuite
- **Builder:** Claude
- **Date:** 2026-12-23

## What changed
- `tools/conformance/ghc_testsuite.py`: `-j N`; tests by name (`DIR/NAME`); the host's own platform in `all.T` conditions instead of macOS on ARM; `test.T` files, `programs/*`, `multimod_compile_and_run`; five more directories; run-time options passed to the program; a directory's own flags (`th`); output through files, so a child left running does not hold the runner; a mismatch in white space alone says so.
- `doc/harness/baselines.md`: new.
- `doc/plans/CONFORMANCE.md`: the triage (YHS-3.2), by cause.
- `doc/harness/TICKETS.md`: rows 3.3 to 3.4b named; 3.4c, 3.4d, 3.7 and 3.8 added.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 3.1 (1) | Counts recorded | yes | `doc/harness/baselines.md` |
| 3.1 (2) | Two runs agree but for listed flaky tests | yes | the flaky list there; four full runs were compared |
| 3.1 (3) | SKIP reasons in `results.tsv` | yes | last column |
| 3.2 (1) | Ranked causes | yes | `doc/plans/CONFORMANCE.md`, section of 2026-12-23 |
| 3.2 (2) | Top causes become tickets | partly | the causes fixed first were those with the most tests per change and those that gave wrong results; the largest left, Template Haskell and type-level features, are lists of many small gaps |

## How I tested
```sh
tools/conformance/ghc_testsuite.py -v -j 4 -t 60
```

## Environment notes
SBCL 2.6.10, Linux x86-64.  Run it on a copy of the tree: a rebuild during the run spoils it.  One test leaves `sleep 7200` processes behind.

## Deviations from the roadmap
Before GATE-2, at the owner's request.  The old runner's first count was 544 of 963; the baseline is the new runner's, on the same commit.

## North-star hooks
Part 3's number, tracked over time.

## Known gaps / follow-ups
- Tests that need C files or `extra_files` built are run without them (ffi, process).
