# Review: YHS-3.15 — Types: equalities, constraints as types, associated defaults

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-24
- **Commit reviewed:** `359cb51`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of the ticket's branch
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 1,060 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 2 passed.  Ratchet: 0 raised (SBCL's warnings 90 to 89).  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

`tools/conformance/ghc_testsuite.py`: 794 of 1,054 pass, from 775.  Of the 20 that newly pass, 18 are this ticket's and 2 (throwto002, threadstatus-9333) depend on timing; so does the one that newly failed, conc016, which passes when run alone (3 of 3).

ECL 21.2.1: builds; all 18 new tests pass.  Two of them stopped in the first run because another process removed a unit's lock while it was looked at; `unit-locked?` now allows for that, and `acquire-unit-lock` checks that the lock is its own where `open` is not exclusive (ECL's).  Four processes started together on an empty cache then compiled 176 units without an error.  After that change: `errors/`, `modules/` and the unit cache's tests, 115 passed on SBCL, and the ratchet.

## Required changes
- Done: 12 new warnings from SBCL (names used before their definitions) fixed.

## Roadmap amendments
None.
