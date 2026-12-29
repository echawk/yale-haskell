# Review: YHS-1.7 — Lint of FLIC and GRIN after every pass

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** `132e81d`

## Verification
The four tickets of this day (YHS-6.1, 1.7, 6.5, 3.6) were checked together, on the last one's commit:

```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
haskell98: 1,091 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 4 passed.  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.  Ratchet: two counts of compiler warnings had risen; definitions moved before their uses, and both are now below the old baseline.

`tools/conformance/ghc_testsuite.py`: 802 of 1,054 pass, from 803.  threadstatus-9333 depends on timing.  conc034 (two threads that wait for each other's value) hangs once in about ten runs; the build before these tickets hangs in it more often.

Real programs against their GHC builds: alex (28 runs), BNFC (10) and language-c (8) give the same output, files and exit codes.

`tests/embed/lint.lisp`: ten pieces of wrong code, each found, in the pass that made it.  Compile time with the lint: 3% more.

## Required changes
- Done: the rule for `return-from` refused a let-bound value that is evaluated in its block; the check for thunks that leave it is in the GRIN lint.

## Roadmap amendments
None.
