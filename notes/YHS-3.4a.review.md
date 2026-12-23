# Review: YHS-3.4a — Wrong results and the runtime (with YHS-3.4b)

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-23
- **Commit reviewed:** `a244e5a`, `b96d40e`, `02809b3`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with every ticket of this batch merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 950 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

`metamorphic.py` on the 13 new tests and on `language` and `syntax`: 506 tests, 4 configurations, 0 mismatches. Fuzzer, seed D1: 300 programs, 0 discrepancies.

`lib/throwto-masking` depends on threads' timing only where it waits half a second for an exception that comes at once; conc014 gave GHC's output 40 times of 40 (before: 9 of 20).

## Required changes
None left (the build warnings, see YHS-3.3.review.md).

## Roadmap amendments
None.
