# Review: YHS-0.3 — `scripts/check.sh`

- **Verdict:** approve
- **Reviewer:** Claude Opus 5.6
- **Date:** 2026-12-22
- **Commit reviewed:** `2b0cbf7`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl      # a clean clone of ng with all six tickets merged
scripts/check.sh -j 4 -t 200                          # as an ordinary user, empty unit cache
```
haskell98: 930 passed after a re-run of 3 tests that could not write files of the same name an earlier root run had left in /tmp (`927 passed, 3 failed`, then `10 passed, 0 failed` for the three and the 7 probes). haskell-1.2: 23 passed (the 20 tests and 3 probes). embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

Read: every stage's exit status reaches the summary. Tried: a failed haskell98 stage, which is reported with its log and does not stop the later stages.

## Required changes
None.

## Notes
The question on CI: leaving haskell-1.2 and embed out on macOS is acceptable; each stage runs on one system at least. With YHS-0.9b merged, CI uses `-j 3`.

## Roadmap amendments
None.
