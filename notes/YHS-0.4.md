# YHS-0.4 — Ratchet counters

- **Status:** review
- **Branch:** ticket/YHS-0.4-ratchet-counters
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `scripts/ratchet.sh`, `scripts/ratchet-baseline.txt`: new. SBCL WARNING and STYLE-WARNING per build log, `ocicl lint` and Mallet per directory, `.xfail` files.
- `scripts/check.sh`: `--ratchet`, and a ratchet stage in `--quick` and the full run.
- `Makefile`: dates the start of each build step, so a log that covers only part of the source is noticed and the build done again.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | Counts recorded | partly | SBCL counts and `.xfail` measured. `ocicl lint src/liquid` is the owner's 691 of 2026-11-12, marked `?`; the other directories and Mallet have no count, as neither tool is on this machine. A `?` count is reported and does not fail |
| 2 | `--ratchet` fails when a count rises and says which | yes | `notes/YHS-0.4/extra-warning.txt` |
| 3 | A deliberate extra warning makes it fail | yes | the same: `RAISED sbcl/compiler/WARNING 94 baseline 93`, exit status 1 |

The roadmap's 4 WARNINGs and 3 STYLE-WARNINGs in `compiler.log` missed those SBCL prints as `COMMON-LISP:WARNING`, which it does outside package CL-USER. All together there are 93 and 109.

## How I tested
```sh
scripts/check.sh --ratchet   # exit status 0; with the extra warning, 1
```

## Environment notes
SBCL 2.6.10, Linux x86-64. With another SBCL a higher count is reported but does not fail, so Homebrew's 2.6.11 on macOS does not break CI.

## Deviations from the roadmap
**Verify (Mallet on mumble macros):** still open. Mallet is a new dependency, so installing it is the owner's decision.

## North-star hooks
None affected.

## Known gaps / follow-ups
- Record the `ocicl lint` counts from a machine with ocicl.
