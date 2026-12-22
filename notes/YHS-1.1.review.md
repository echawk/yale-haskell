# Review: YHS-1.1 — Safe mode for program and library units

- **Verdict:** approve
- **Reviewer:** Claude (the session that also finished the ticket, so not an independent reader)
- **Date:** 2026-12-22
- **Commit reviewed:** `eb3cffa`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with every ticket of this batch merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 937 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed (counts include the runner's probes). Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

The emitted Lisp of a program with `Data.Map`, classes and records is the same before and after, apart from the numbers in generated names. `tests/haskell98/smoke` passes at level 3.

## Required changes
None.

## Roadmap amendments
None.
