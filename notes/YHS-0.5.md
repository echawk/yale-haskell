# YHS-0.5 — Submodule in setup docs and tests

- **Status:** review
- **Branch:** ticket/YHS-0.5-submodule-setup
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `README.md`, `doc/GUIDE.md`: `git submodule update --init` in the build steps.
- `tools/microcabal/survey.sh`, `hackage-survey.sh`: skip with a message when the submodule is absent (the second tries to fetch it first).
- `tools/microcabal/mcabal`: names the command when it cannot fetch the submodule.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | Setup docs | yes | the two files |
| 2 | Skips name the command | yes | `SKIPPED: the submodule is absent; run: git submodule update --init tools/microcabal/MicroCabal` |
| 3 | List of tests and runners | yes | below |

No test of `tests/` needs the submodule. The runners that do:
- directly: `tools/microcabal/survey.sh`;
- through `tools/microcabal/mcabal`, which fetches it on first use: `hackage-survey.sh`, `tools/conformance/helium/setup.sh`, `tools/conformance/kics2/{setup,libs}.sh`.

## How I tested
`tools/microcabal/survey.sh` without the submodule: the message above, exit status 0. `shellcheck` clean. The checkout all of this branch was tested in has no submodule.

## Environment notes
None.

## Deviations from the roadmap
None.

## North-star hooks
None affected.

## Known gaps / follow-ups
None.
