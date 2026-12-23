# Review: YHS-0.7 — ECL and ABCL baselines (the ECL part)

- **Verdict:** approve the ECL part; the ticket stays open for ABCL
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-23
- **Commit reviewed:** `d531f68`

## Verification
```sh
git clone -b ticket/YHS-0.7-ecl-baseline . gate && cp -r <libraries> gate/ocicl
scripts/check.sh -j 4 -t 200                        # SBCL 2.6.10, as an ordinary user, empty unit cache
```
haskell98: 999 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

On ECL 21.2.1: haskell98 995 passed, 3 failed of 998, with 1 skipped. The causes of the 3 are in PORTABILITY.md. The thread tests passed in three more runs; before the last fix `lib/throwto-masking` failed in most runs and the suite's single run had not shown it.

## Required changes
None left.

## Roadmap amendments
None.
