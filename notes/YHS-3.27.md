# YHS-3.27 — odds and ends, and two of GHC's own tools

- **Status:** done
- **Branch:** ticket/YHS-3.27-more-odds (its first commit is below YHS-6.13)
- **Builder:** Claude
- **Date:** 2026-12-30

- Arrows: `f -< e :: t`, the signature being `e`'s (GHC's arrowrun004).
- GHC.TypeLits: `SomeChar`, `someCharVal`, `sameChar`, `charVal'`, `withKnownChar`, `withSomeSChar`.
- GHC.List exports `foldr'`, which it named and did not have.

GHC 9.4.7's `utils/genprimopcode` (its lexer and parser made by alex and happy as Yale Haskell runs them) and `utils/genapply` run unchanged. All 19 outputs of the first, from the compiler's primops.txt.pp, and both of the second are the same as from their GHC builds, about 1.2 MB in all.
