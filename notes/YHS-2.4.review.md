# Review: YHS-2.4 — Random programs against GHC (with YHS-2.5, 2.5a and 2.5b)

- **Verdict:** approve
- **Reviewer:** Claude (the session that also finished the ticket, so not an independent reader)
- **Date:** 2026-12-22
- **Commit reviewed:** `f1161dc`, `901e317`, `06412af`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with every ticket of this batch merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 937 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed (counts include the runner's probes). Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

**A new seed on the merged build:**
```text
seed C1: 600 programs, 4 configurations, 0 discrepancies, 1 rejected by GHC (181 s)
```
**2.5a:** the expected output of `prelude/gcd-zero.hs` is GHC's. **2.5b:** `language/unused-local-recursion.hs` fails on the build before the fix and passes in all four configurations after it.

## Required changes
None. The rejected program is a generator slip: a class method's default uses `rem` without `Integral`. GHC 9.4.7 stood in for 9.14.1; repeat a run with 9.14.1 before GATE-2.

## Roadmap amendments
Rows YHS-2.5a and YHS-2.5b added to §8.
