# YHS-6.7 — Data.Word and Data.Int in machine words

- **Status:** done
- **Branch:** ticket/YHS-6.7-sized-integers (on YHS-6.6)
- **Builder:** Claude
- **Date:** 2026-12-29

The 64-bit types computed with Integers and took the result modulo 2^64: two or three bignums for each operation of a hash function or random number generator.

## What changed
- `src/runtime/prims.mumble`, `lib/haskell98/Data/BitsPrims.hi`: primitives for the 64-bit types, with the range declared, which SBCL compiles to machine arithmetic; a bignum is made only for the result of a whole expression, if it needs one. For the smaller types, primitives that keep the low bits of an Int. In another Lisp the same forms are plain Common Lisp.
- `tools/gen/gen-intword.py`, and so `Data/Word.hs` and `Data/Int.hs`: the methods are one or two primitives and are inlined. `rotate` is a primitive too. The generator now writes all of both files (some of Word.hs was added by hand).
- `backend/optimize.mumble`: a shift by a constant is known not to fail (`optimize-shift`).

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | A measured gain | yes | bench/RESULTS.md: xorshift on Word64 8 times faster, murmur on Word32 3 times |
| 2 | Same results | yes | `lib/sized-integers-all`: every operation at the ends of the ranges, beside Integers; its output is GHC's |

## Known gaps / follow-ups
- A Word64 above 2^62 is still boxed between functions, as a Double is.
