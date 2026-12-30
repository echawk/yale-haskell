# Review: YHS-6.13, YHS-3.27, YHS-1.9, YHS-3.28, YHS-6.14 and YHS-1.10 — float-in, odds and ends, coverage and messages, the Bluespec compiler, compare, rigid type variables

- **Verdict:** approved
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-30
- **Commit reviewed:** the tip of ticket/YHS-1.10-escape before this file's last change

## Verification
```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
shellcheck, build, ratchet (0 raised), haskell98 1,154 of 1,154, messages 162, cache 1, haskell-1.2 28 and embed 4 pass. liquid fails on `pos/bool03.fq` alone, which wants a newer Z3 than Ubuntu's 4.8.12.

`tools/conformance/ghc_testsuite.py`: 875 of 1,054 pass, 874 before these tickets. One passes or fails by chance, `unpack_sums_6`, which wants one loop to take less time than another. A first run, before YHS-1.10's last commits, refused four right programs (T18324, T24411, T3207, gadt/while); they pass, and `language/restricted-polymorphic` keeps one of their kinds.

`tools/conformance/ghc_should_fail.py typecheck`: of the 678 that GHC 9.4.7 refuses 270 are let through (notes/YHS-1.10.md).

Fuzzer: seed 6500, programs 0 to 351, each pass switched off alone: no discrepancy. (YHS-6.13 had 1,000 of its own; its note.)

Metamorphic: `ord-instances`, `restricted-polymorphic`, `big-case-default` and `handle-encodings` in 18 configurations: they agree.

Real programs against their GHC builds: the 45 runs of alex, BNFC, language-c, haskell-src-exts, MicroHs, happy, djinn, lhs2TeX, hsc2hs and Cabal's parser that are compared give what they gave: 44 the same, and language-c's compute_size differs in one error's text, as before.

The Bluespec compiler, built with these tickets in: its library of 128 files compiles, and of the commands of its own test suite that need no simulator, m4 or bluetcl 4,379 give what is expected and 57 do not: 29 want a file, an order or a user that the script does not give them (an ordinary one, for unreadable files), 6 what bluetcl makes, and 5 GHC's limits on memory; 4 wait for z3, which stands in for Yices; 5 show names in another order, which bsc takes from the order in which it first meets them and so from how its Haskell compiler evaluates; 8 are too slow or too big here, with 90 s and 4 GB (mkTH, Mpmc_TLM, TbEnv, the three of perf-creg-blowup, handshake_protocol's Design).

Speed: bench/RESULTS.md. Over nofib's programs YHS-6.14 changes nothing beyond the noise between runs.

Not run: ECL, since YHS-3.17; a Mac, whose run in CI is to be read after the push; Agda and its libraries, since YHS-3.26.

## Required changes
- Done: a module compiled again alone, its imports loaded from the cache, could be refused, as an instance's type variable got the name of a class method's (YHS-1.9's change for its messages). Found by chance while YHS-1.10 was written; no test compiled one module of several again. `tests/cache/run-tests` does.
- Done: `signature-too-general` was defined twice in the type checker, and the second definition won; the first caller stopped with a Lisp error.
- Done: a test that this repository had, `language/rank-n-nested`, was a program that GHC refuses.

## Roadmap amendments
None.
