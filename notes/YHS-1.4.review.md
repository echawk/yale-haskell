# Review: YHS-1.4 — Metamorphic runner

- **Verdict:** approve
- **Reviewer:** Claude (the session that also finished the ticket, so not an independent reader)
- **Date:** 2026-12-22
- **Commit reviewed:** `39a1739`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with every ticket of this batch merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 937 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed (counts include the runner's probes). Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

**The areas the note left out**, and `language` again after YHS-2.5b:
```text
tools/conformance/metamorphic.py -j 4 tests/haskell98/{language,lib,th,ffi,system}
749 tests, 4 configurations: 4 STDOUT, 2992 ok; 1 tests with a mismatch (597 s)
```
The one is `system/directory.hs`, in every configuration, because the run was as root. So no optimizer or back-end setting changes the result of a test. `test_metamorphic.py`: OK.

## Required changes
None. Criterion 4 (`check.sh` runs it) and the ratchet part of 3 are left to YHS-1.6, whose subject they are.

## Roadmap amendments
None.
