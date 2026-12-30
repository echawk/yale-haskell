# Review: YHS-6.13, YHS-3.27, YHS-1.9, YHS-3.28, YHS-6.14 and YHS-1.10 — float-in, odds and ends, coverage and messages, the Bluespec compiler, compare, rigid type variables

- **Verdict:** @VERDICT@
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-30
- **Commit reviewed:** the tip of ticket/YHS-1.10-escape before this file's last change

## Verification
```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
@GATE@

`tools/conformance/ghc_testsuite.py`: 875 of 1,054 pass, 874 before these tickets. One passes or fails by chance, `unpack_sums_6`, which wants one loop to take less time than another. A first run, before YHS-1.10's last commits, refused four right programs (T18324, T24411, T3207, gadt/while); they pass, and `language/restricted-polymorphic` keeps one of their kinds.

`tools/conformance/ghc_should_fail.py typecheck`: @SHOULD@

Fuzzer: @FUZZ@

Metamorphic: `ord-instances`, `restricted-polymorphic`, `big-case-default` and `handle-encodings` in 18 configurations: @META@

Real programs against their GHC builds: the 45 runs of alex, BNFC, language-c, haskell-src-exts, MicroHs, happy, djinn, lhs2TeX, hsc2hs and Cabal's parser that are compared give what they gave: 44 the same, and language-c's compute_size differs in one error's text, as before.

The Bluespec compiler, built with these tickets in: @BSC@

Speed: bench/RESULTS.md. Over nofib's programs YHS-6.14 changes nothing beyond the noise between runs.

Not run: ECL, since YHS-3.17; a Mac, whose run in CI is to be read after the push; Agda and its libraries, since YHS-3.26.

## Required changes
- Done: a module compiled again alone, its imports loaded from the cache, could be refused, as an instance's type variable got the name of a class method's (YHS-1.9's change for its messages). Found by chance while YHS-1.10 was written; no test compiled one module of several again. `tests/cache/run-tests` does.
- Done: `signature-too-general` was defined twice in the type checker, and the second definition won; the first caller stopped with a Lisp error.
- Done: a test that this repository had, `language/rank-n-nested`, was a program that GHC refuses.

## Roadmap amendments
None.
