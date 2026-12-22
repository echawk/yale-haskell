# Review: YHS-0.4 — Ratchet counters

- **Verdict:** approve
- **Reviewer:** Claude Opus 5.6 (the session that also finished the ticket, so not an independent reader)
- **Date:** 2026-12-22
- **Commit reviewed:** `ticket/YHS-0.4-ratchet-counters`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl      # a clean clone of ng with all six tickets merged
scripts/check.sh -j 4 -t 200                          # as an ordinary user, empty unit cache
```
haskell98: 930 passed after a re-run of 3 tests that could not write files of the same name an earlier root run had left in /tmp (`927 passed, 3 failed`, then `10 passed, 0 failed` for the three and the 7 probes). haskell-1.2: 23 passed (the 20 tests and 3 probes). embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

## Required changes
None.

## Notes
Mallet remains the owner's decision, and the `ocicl lint` counts need a machine with ocicl. Until then those counters only report.

## Roadmap amendments
None.
