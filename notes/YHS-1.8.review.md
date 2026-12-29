# Review: YHS-1.8, 6.11, 6.12 and YHS-3.24 to 3.26 — messages about instances and signatures; numbers shown, cheap expressions early, more inlining; type errors put off, reify of a module's own names, gaps from GHC's tests

- **Verdict:** @VERDICT@
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-29
- **Commit reviewed:** @COMMIT@

## Verification
```sh
scripts/check.sh -j 4 -t 200        # a clean clone, an ordinary user, an empty unit cache, YALE_HASKELL_LINT=1
```
@GATE@

`tools/conformance/ghc_testsuite.py`: 864 of 1,054 with YHS-3.24 in, 872 with a first version of YHS-3.26. The one that passed before and failed there, T6117, was a loop reported where there is none; it passes with the fix (notes/YHS-6.12.md).

Metamorphic: `language/strict-field-let`, `language/cheap-early`, `language/strict-letrec-order`, `language/specialize`, `language/arity-raising`, `lib/numeric` and two more in 17 configurations: they agree.

Fuzzer: seed 6200, 1,000 programs in 17 configurations each, with YHS-3.25: one discrepancy, 6200/76 (below). @FUZZ@

Real programs against their GHC builds: @REAL@

Speed: bench/RESULTS.md, the sections on YHS-6.11 and YHS-6.12.

Not run: ECL, since YHS-3.17; and a Mac, whose run in CI is to be read after the push.

## Required changes
- Done: with inlining off, a constructor test was folded to a variable outside the `let` that binds it (6200/76, found by the lint in the fuzzer's run; `language/strict-field-let`).
- Done: with more inlining, a strict value of a recursive `let` was computed before one it needs (found by `language/specialize` and `lib/numeric`; `language/strict-letrec-order`).
- Done: nofib's sorting took 1.7 times its time, as two kinds of dictionary were no longer known to the modules that import them (found by the benchmarks).
- Done: a dictionary that refers to itself was reported as a loop once its function was inlined (found by GHC's testsuite, T6117); and the optimizer followed `a = a` for ever, which was so before (`language/loops-reported`).

## Roadmap amendments
None.
