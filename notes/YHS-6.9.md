# YHS-6.9 — gcd by the host

- **Status:** done
- **Branch:** ticket/YHS-6.9-gcd (on YHS-6.8)
- **Builder:** Claude
- **Date:** 2026-12-29

Exact fractions divide by a `gcd` at every operation, and `gcd` was the Prelude's loop over `rem`, through a dictionary where the type was not known. It is a method of Integral now (`gcdOf`, hidden from programs as Floating's `log1p` is), with that loop as its default and Common Lisp's `gcd` for Int and Integer. As in GHC, `gcd minBound 0 :: Int` is minBound.

nofib's gc/power, power series over fractions: 7.2 s to 3.9 s, a third of the memory allocated.  Test: `lib/gcd-types`.
