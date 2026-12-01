# YHS-0.6 — Stale facts

- **Status:** review
- **Branch:** ticket/YHS-0.6-stale-facts
- **Builder:** Codex
- **Date:** 2026-12-01

## What changed

- README: date the extension probe count and package estimate; retain the date of performance and size figures.
- `doc/plans/GHC-EXTENSIONS.md` and `doc/plans/README.md`: record the current probe run while preserving historical counts.

## Acceptance criteria

| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Re-run `extensions.py` | yes | Scratch-cache run: `139 of 140 pass`. |
| 2 | Date the README probe count | yes | README says 139/140 on 2026-11-27. |
| 3 | Check other README counts against plans | yes | Package estimate updated from 80 to the dated 160 in `doc/plans/ROADMAP.md`; performance and size figures explicitly dated 2026-10-31. |

## How I tested

```sh
XDG_CACHE_HOME=/private/tmp/yhs-0.6-xdg-cache YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-unit-cache make
env YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-cache tools/bound 3600 tools/conformance/extensions.py
env YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-test-cache make test
env YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-test-cache tests/run-tests -v tests/haskell98/language/derived-read-large-record.hs
XDG_CACHE_HOME=/private/tmp/yhs-0.6-xdg-cache YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-unit-cache tools/bound 900 make test
git diff --check
```

`make` passed on 2026-12-01 after setting `XDG_CACHE_HOME` and `YALE_HASKELL_CACHE_DIR` to scratch paths; without the ASDF scratch path, the sandbox denied writes under `/Users/ethan/.cache/common-lisp`. The probe runner printed `139 of 140 pass` on 2026-11-27. A `make test` run on 2026-11-27 printed `924 passed, 1 failed` after `derived-read-large-record.hs` timed out at 120 seconds; an isolated rerun also timed out. On 2026-12-01 the coordinating agent reported the current `ng` baseline as `925 passed, 0 failed`. A fresh full run on this branch was started but stopped at the coordinator request to avoid competing with its ECL suite. This branch changes documentation only. The initial probe run without a scratch cache reported 0/140 because the sandbox could not write to the home cache; that result is excluded.

## Environment notes

The worktree is `/private/tmp/yhs-0.6`; `ocicl` links to the main checkout installed dependencies. Scratch unit and ASDF caches were used because the sandbox cannot write to the default user cache paths.

## Deviations from the roadmap

The earlier full suite timed out once on `derived-read-large-record.hs`; the coordinating agent later confirmed the current `ng` baseline at 925/925. Per coordination, I did not run a competing full suite while its ECL suite was active. The documentation changes are ready for reviewer validation.

## North-star hooks

None affected; documentation only.

## Known gaps / follow-ups

- Reviewer should rerun the required suite gates when the concurrent ECL run finishes.

## Questions for the reviewer

- Please confirm the ticket branch passes the standard suite gates in the review environment.
