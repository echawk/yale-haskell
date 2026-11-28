# YHS-0.6 — Stale facts

- **Status:** blocked
- **Branch:** ticket/YHS-0.6-stale-facts
- **Builder:** Codex
- **Date:** 2026-11-27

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
make
env YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-cache tools/bound 3600 tools/conformance/extensions.py
env YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-test-cache make test
env YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-0.6-test-cache tests/run-tests -v tests/haskell98/language/derived-read-large-record.hs
git diff --check
```

`make` passed. The probe runner printed `139 of 140 pass`. `make test` printed `924 passed, 1 failed` after `derived-read-large-record.hs` timed out at 120 seconds. The isolated rerun timed out at 120 seconds as well. This is a pre-change baseline failure on an unmodified test. The initial probe run without a scratch cache reported 0/140 because the sandbox could not write to the home cache; that result is excluded.

## Environment notes

The worktree is `/private/tmp/yhs-0.6`; its `ocicl` symlink points to the main checkout's installed dependencies. Scratch unit caches were used because the sandbox cannot write under `~/.cache/yale-haskell/`.

## Deviations from the roadmap

The start-ticket workflow stopped after the failing baseline. The planned documentation edit is committed for review, but the ticket cannot be marked `review` until the baseline failure is resolved.

## North-star hooks

None affected; documentation only.

## Known gaps / follow-ups

- Investigate `derived-read-large-record.hs` timing out in this worktree and rerun the required gates.
- CCL work needs a separate ticket. The user's Makefile edit remains in the main checkout.

## Questions for the reviewer

- Does `derived-read-large-record.hs` pass in the reviewer environment at the standard 120-second limit?
