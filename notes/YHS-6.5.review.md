# Review: YHS-6.5 — Full laziness

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** `6d7723c`

## Verification
The four tickets of this day (YHS-6.1, 1.7, 6.5, 3.6) were checked together, on the last one's commit:

```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
haskell98: 1,091 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 4 passed.  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.  Ratchet: two counts of compiler warnings had risen; definitions moved before their uses, and both are now below the old baseline.

`tools/conformance/ghc_testsuite.py`: 802 of 1,054 pass, from 803.  threadstatus-9333 depends on timing.  conc034 (two threads that wait for each other's value) hangs once in about ten runs; the build before these tickets hangs in it more often.

Real programs against their GHC builds: alex (28 runs), BNFC (10) and language-c (8) give the same output, files and exit codes.

The pass on and off, nofib, the same day: 3.07 and 2.77 times GHC -O2; nothing more than 9% slower; no program holds more than 35 MB more.

`tools/fuzz/run --seed 651 --count 1000`: 1,000 programs, 4 configurations, no discrepancy (2 rejected by GHC).  `tools/conformance/metamorphic.py`: 515 tests in 4 configurations, and 319 with each of the passes switched off in turn; the only difference is the counts in `language/float-out`, which the passes `float` and `constant` make.

## Required changes
- Done: the first version moved whatever it could.  mate allocated 66% more, ansi twice as much; the rules on leaving loops, arguments and results came from that.
- Done: `language/float-out` counts what the pass saves, so `metamorphic.py` doesn't run it with the pass off (`-- metamorphic: needs float`).

## Roadmap amendments
None.
