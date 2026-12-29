# Review: YHS-3.17 — GHC's tests: defaults by class, main by name, GADT equalities, lazy ST

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** `a59877a`

## Verification
```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
haskell98: 1,104 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 4 passed.  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.  Ratchet: one style warning more, a function used before its definition, declared since; no count is above its baseline.

`tools/conformance/ghc_testsuite.py`: 842 of 1,054 pass, from 802; none that passed before fails.  conc034, which hung in one run of ten, passed 30 of 30.

Real programs against their GHC builds: alex (28 runs), BNFC (10) and language-c (8) give the same output, files and exit codes, but for one run's error message, which names the program and shows a source line.

ECL 21.2.1: `modules`, `smoke`, and the new tests of `lib` and `language` pass, 102 of 103; the other compiles Template Haskell's library first, which takes ECL's C compiler longer than the limit of 550 s.

## Required changes
- Done: a lambda's or an alternative's pattern signature left its type variable in scope for what follows (found by the new test).
- Done: `fromRational . toRational` in a program is not `realToFrac`: GHC's T9810 sees a NaN's Rational. The optimizer now tells them apart.

## Roadmap amendments
None.
