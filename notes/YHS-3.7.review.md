# Review: YHS-3.7 and YHS-3.9 — Error messages with their place, when compiling and when running

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-23
- **Commit reviewed:** `9e151dc`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with both tickets merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 995 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

`tools/conformance/ghc_testsuite.py`: 715 of 1,054 pass, from 712, and T10845 after the last change; no test that passed before fails.

Found on the way and fixed: `deriving via` was no longer read; a constructor's hidden dictionaries were counted as its arguments; the location of `head` was built at each call, which made a loop seven times slower; the prompt ran a definition whose text did not parse.

## Required changes
None left.

## Roadmap amendments
YHS-3.9 is added to doc/harness/TICKETS.md.
