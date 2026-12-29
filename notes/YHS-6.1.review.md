# Review: YHS-6.1 — Performance baseline

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** `6bced32`

## Verification
The four tickets of this day (YHS-6.1, 1.7, 6.5, 3.6) were checked together, on the last one's commit:

```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
haskell98: 1,091 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 4 passed.  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.  Ratchet: two counts of compiler warnings had risen; definitions moved before their uses, and both are now below the old baseline.

`tools/conformance/ghc_testsuite.py`: 802 of 1,054 pass, from 803.  threadstatus-9333 depends on timing.  conc034 (two threads that wait for each other's value) hangs once in about ten runs; the build before these tickets hangs in it more often.

Real programs against their GHC builds: alex (28 runs), BNFC (10) and language-c (8) give the same output, files and exit codes.

`bench/compare-nofib` over 99 programs, before and after: 3.9 to 3.1 times GHC -O2 (geometric mean).  Fuzzing and the metamorphic runs: with YHS-6.5.

## Required changes
- Done: the first limit for the nursery was a fixed size, which the compiler's own data filled; it is relative to what survives now.
- Done: a partial application computed its arguments again at each call.  Found by the four programs that were 40 times slower than GHC, not by a test; `language/sharing-kept` counts evaluations now.

## Roadmap amendments
None.
