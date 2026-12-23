# Review: YHS-3.3 — Missing names, syntax and deriving (with YHS-3.4)

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-23
- **Commit reviewed:** `25f0029`, `c9c0a6c`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with every ticket of this batch merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 950 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

**GHC's testsuite** (4 full runs): 599, 657, 670, 700 of 1,054; no test that passed first fails in the last run.

## Required changes
None left. The first gate found 8 new build warnings (uses before definitions); fixed in the commits of YHS-3.4b.

## Roadmap amendments
None.
