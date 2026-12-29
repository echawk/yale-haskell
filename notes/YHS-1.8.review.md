# Review: YHS-1.8, 6.11, 6.12 and YHS-3.24 to 3.26 — messages about instances and signatures; numbers shown, cheap expressions early, more inlining; type errors put off, reify of a module's own names, gaps from GHC's tests

- **Verdict:** approved
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** the tip of ticket/YHS-3.26-ghc-odds before this file's last change

## Verification
```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
shellcheck, build, ratchet (nothing raised), haskell98 1,142 passed, haskell-1.2 28, embed 4.  liquid fails on fq/pos/bool03.fq alone, as before, for the Z3 version here.  (Before the fix to 6300/554, after which haskell98 ran again.)

`tools/conformance/ghc_testsuite.py`: 874 of 1,054, from 853 before YHS-3.24; none newly failing. An earlier run had 872, with T6117 failing: a loop reported where there is none, fixed (notes/YHS-6.12.md).

Metamorphic: `language/strict-field-let`, `language/cheap-early`, `language/strict-letrec-order`, `language/specialize`, `language/arity-raising`, `lib/numeric` and two more in 17 configurations: they agree.

Fuzzer: seed 6200, 1,000 programs in 17 configurations each, with YHS-3.25: one discrepancy, 6200/76 (below). Seed 6300, 1,000 more, with YHS-3.26 but for its last two changes to instances' contexts and the fix to this: one discrepancy, 6300/554 (below); two programs GHC rejects (853 and 981, the generator's fault).

Real programs against their GHC builds: alex (28 runs), BNFC (10) and language-c (8) give the same output, files and exit codes, but for one run's error message, which names the program and shows a source line, as before.

Speed: bench/RESULTS.md, the sections on YHS-6.11 and YHS-6.12.

Not run: ECL, since YHS-3.17; and a Mac, whose run in CI is to be read after the push.

## Required changes
- Done: with inlining off, a constructor test was folded to a variable outside the `let` that binds it (6200/76, found by the lint in the fuzzer's run; `language/strict-field-let`).
- Done: with more inlining, a strict value of a recursive `let` was computed before one it needs (found by `language/specialize` and `lib/numeric`; `language/strict-letrec-order`).
- Done: nofib's sorting took 1.7 times its time, as two kinds of dictionary were no longer known to the modules that import them (found by the benchmarks).
- Done: with the inliner off, a field looked for in a value of another constructor, in a branch that is not reached, put NIL in the program (6300/554; old; `language/select-in-dead-branch`).
- Done: two definitions stood after their first use (found by the ratchet).
- Done: a dictionary that refers to itself was reported as a loop once its function was inlined (found by GHC's testsuite, T6117); and the optimizer followed `a = a` for ever, which was so before (`language/loops-reported`).

## Roadmap amendments
None.
