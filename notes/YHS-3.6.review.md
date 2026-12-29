# Review: YHS-3.6 — Compile-time benchmark; interfaces as data

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** `3b84657`

## Verification
The four tickets of this day (YHS-6.1, 1.7, 6.5, 3.6) were checked together, on the last one's commit:

```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
haskell98: 1,091 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 4 passed.  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.  Ratchet: two counts of compiler warnings had risen; definitions moved before their uses, and both are now below the old baseline.

`tools/conformance/ghc_testsuite.py`: 802 of 1,054 pass, from 803.  threadstatus-9333 depends on timing.  conc034 (two threads that wait for each other's value) hangs once in about ten runs; the build before these tickets hangs in it more often.

Real programs against their GHC builds: alex (28 runs), BNFC (10) and language-c (8) give the same output, files and exit codes.

`bench/compile-time`, both builds in one session: 0.37 to 0.45 of the time for a first compile.  `tools/build/warm` with `YALE_HASKELL_TRACE=1`: no module's interface had to be compiled as code.

ECL 21.2.1 builds, and stores and reads interfaces as data; `modules`, `smoke`, `syntax` and `runtime-errors` pass there but for two tests that import Data.Graph or Template Haskell first: those modules' code takes ECL's C compiler minutes, as before, and the tests' limit of 200 s ran out.

## Required changes
- Done: `case` keys given twice under two names (`if` and `lisp:if` are one symbol), found by the ratchet.

## Roadmap amendments
None.
