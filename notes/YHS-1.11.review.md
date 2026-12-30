# YHS-1.11 and YHS-1.12 — review

- **Verdict:** @VERDICT@
- **Reviewer:** Claude (the session that also wrote the tickets, so not an independent reader)
- **Date:** 2026-12-30
- **Commit reviewed:** the tip of ticket/YHS-1.11-kinds before this file's last change

## Ran

- Gate from a clean clone, as an ordinary user: @GATE@
- GHC's testsuite: @GHC@
- `ghc_should_fail.py typecheck`: @SHOULD@
- Real programs: @REAL@
- The Bluespec compiler: @BSC@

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
