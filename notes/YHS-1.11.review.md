# YHS-1.11 and YHS-1.12 — review

- **Verdict:** approved
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-30
- **Commit reviewed:** the tip of ticket/YHS-1.11-kinds before this file's last change

## Ran

- Gate from a clean clone, as an ordinary user: shellcheck, build, haskell98 1,156 of 1,156, messages 177, cache 1, haskell-1.2 28 and embed 4 pass; ratchet 0 raised, after two unused variables it showed were taken out. liquid fails on `pos/bool03.fq` alone, which wants a newer Z3 than Ubuntu's 4.8.12.
- GHC's testsuite: 875 of 1,054, none newly failing.
- `ghc_should_fail.py typecheck`: 263 of the 679 programs that GHC refuses are let through (270 of 678 before the two tickets). The 8 that GHC accepts and this does not are not from these checks, but for one (T15648a) that timed out while its library was compiled and compiles in 2 s.
- Real programs: 45 runs give what they gave (langc's compute_size alone differs from GHC's, as before).
- The Bluespec compiler: compiles; the 383 commands of its suite's `bsc.bugs` that ran in 100 s end as with the compiler before.

## Read

- Both checks can only refuse, so the risk is a right program refused.  Each unknown
  answers "let it through": `unify-kinds` for `?`, `types-apart?` for all but its three
  sure cases.  Everything here that is known to be right was compiled with them.
- Agda and its libraries, the heaviest users of kinds and of coerce, are not on
  this machine and were not compiled with them.  `YALE_HASKELL_KINDS=0` is
  there for the first; the second has no switch, since a coerce it refuses would
  take one representation for another.
- `infer-group-kinds` runs a group again to report its errors, with new variables:
  the first run's bindings are not reused.
- The kinds are in the unit cache with the definitions, so a module compiled against cached ones is
  checked as one compiled with them (`tests/cache` and the library's own units).
- `check-coercions` runs at every signature over the coerces still open.  There are few in a
  module; it is not measurable in the compile times above.
- `lookup-instance/type-1` now looks at the number of the type's arguments.  Where no
  instance has that number it answers as before.
