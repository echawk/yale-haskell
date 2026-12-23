# Review: YHS-3.8 — A type with one constructor of one lazy field is a value of its own

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-23
- **Commit reviewed:** `943816e`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with the ticket merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 996 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

`tools/conformance/ghc_testsuite.py`: 718 of 1,054 pass; no test that passed before fails.

## Required changes
None left.

## Roadmap amendments
None.
