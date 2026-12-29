# Review: YHS-6.6 to 6.10 and YHS-3.18 to 3.23 — functions called once, sized integers, group arities, gcd, the list monad, Double's methods; GADT givens, ApplicativeDo, implicit parameters, unboxed zeros, stack overflows, contexts at whole types

- **Verdict:** approved
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** the tip of ticket/YHS-3.23-typeable-app before this file's last change

## Verification
```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
shellcheck, build, ratchet (nothing raised), haskell98 1,119 passed, haskell-1.2 28, embed 4.  liquid fails on fq/pos/bool03.fq alone, as before, for the Z3 version here.

`tools/conformance/ghc_testsuite.py`, with YHS-6.6 to 6.10 in: 842 of 1,054 pass, as before them; the one that passed before and fails now, `unpack_sums_6`, compares two running times and says itself that it is fragile. tcrun039 and tcrun029 pass with YHS-3.18, ado001, ado011 and T13875 with 3.19, tcrun023 and T18627 with 3.20, arr018 with 3.21, conc012, process006 and process009 with 3.22, T25998 with 3.23 (each run alone).

Metamorphic: eight tests of these tickets' code and bench/modern/starray in 17 configurations: they agree, but for lib/unboxed-bool-array without the inliner (below); with the fix it agrees too.

Fuzzer: seed 6100, 1,000 programs in 17 configurations each: one discrepancy, 6100/493, on which SBCL's compiler ran out of stack (below); one program GHC rejects (433, the generator's fault).  Programs 608 to 999 ran with the fix in.

Real programs against their GHC builds: alex (28 runs), BNFC (10) and language-c (8) give the same output, files and exit codes, but for one run's error message, which names the program and shows a source line, as before.

Speed: bench/RESULTS.md, "Functions called once, arities of groups, words and gcd". gc/constraints takes twice its time, for a tree that is now kept, as the section says.

Not run: ECL, since YHS-3.17; and a Mac. YHS-6.1's crash on arm64 was found by the Mac run in CI, so that run is to be read after the push.

## Required changes
- Done: a specialization used once was inlined into itself when its calls through a dictionary became calls of it (found by the lint, in two tests).
- Done: a constructor's variables were looked up under another key than they were kept, so that no constructor had its part of a datatype context (found by the gate).
- Done: `seq x x` was kept, which left a loop that passes its own parameter on, and SBCL's compiler does not end on one (found by the fuzzer; `language/fold-same-pair`).
- Done: a bit vector refused a `Bool` that came as an evaluated thunk (found by the metamorphic run; notes/YHS-3.21.md).
- Done: `seq-app?` and `wrap-int64` were each defined twice (found by the ratchet).

## Roadmap amendments
None.
