# Review: YHS-3.4c — Faults that GHC's testsuite found (with YHS-3.4d)

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-23
- **Commit reviewed:** `99357d8`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with both tickets merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 954 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

`tools/conformance/ghc_testsuite.py`: 712 of 1,054 pass, from 700; no test that passed before fails.  `metamorphic.py` on the 4 new tests: 4 configurations, 0 mismatches.

The first fix of T5759 gave the expected output and was still wrong: a default method of the same instance, which the test never calls, read memory that was not a dictionary.  `language/instance-every-type-fundep` calls them.

## Required changes
None left (one unused variable, which the ratchet reported).

## Roadmap amendments
None.
