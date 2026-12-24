# Review: YHS-3.11 to YHS-3.14 — Missing features: Template Haskell, records, types, syntax

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-24
- **Commit reviewed:** `@COMMIT@`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone with the tickets merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
@RESULT@

`tools/conformance/ghc_testsuite.py`: 775 of 1,054 pass, from 720.  Two that passed before fail now, throwto002 and threadstatus-9333; both depend on how threads are scheduled, and fail on this machine with the earlier build too (doc/harness/baselines.md).

@ECL@

## Required changes
- Done: 12 new warnings from SBCL (names used before their definitions) fixed.
- Done: `reify-fixity-builtin.stdout` was not GHC's output (`reifyFixity '(+)` is `Just (Fixity 6 InfixL)`).

## Roadmap amendments
None.
