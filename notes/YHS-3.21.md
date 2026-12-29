# YHS-3.21 — A new unboxed array holds zeros

- **Status:** done
- **Branch:** ticket/YHS-3.21-unboxed-zeros (on YHS-3.20)
- **Builder:** Claude
- **Date:** 2026-12-29

`newArray_` of an `STUArray` or `IOUArray` gave elements that were errors when read; GHC's holds zeros, and programs count in such arrays without writing them first (GHC's arr018). The instances have a context now, `UElt e => MArray (STUArray s) e (ST s)`, whose class gives the type's zero (`Data/Array/Base.hs`): the types GHC has instances for.

That made array loops three times slower, as the dictionary of a class with one method is that method's value, here a constant (`0`, `False`), which neither the selector of a dictionary function's call nor specialization took for a dictionary. They do now (`dictionary-value?`, `backend/optimize.mumble`), and the loops take the time they took.

| program | before (s) | with the context (s) | and constants as dictionaries (s) |
|---|---|---|---|
| a sieve and a table of 3,000,000 | 0.68 | 1.9 | 0.75 |
| bench/modern/starray | 0.54 | 1.9 | 0.55 |

Not done: a `UArray` made by `listArray` with too few elements still has errors in the rest (GHC: zeros), as `UArray` is `Array` here.

## After the metamorphic runs (2026-12-29)

A bit vector (an unboxed array of `Bool`) refused a value that came as an evaluated thunk, which it does where the write is not inlined (`--optimizers=-inline`, or none); now that `newArray_` makes one too, `lib/unboxed-bool-array` showed it. `bool-bit` forces such a value.
