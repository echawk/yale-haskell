# YHS-1.45: equalities in library modules, whatever was loaded before

What an equality in a context (`LTI :: Compare a b ~ 'LT => OrderingI a b`) means is PreludeModern's class TypeEquality.
A program's module has it by its extensions; a library module has to import it, and GHC.TypeOrd and Data.Type.Equality
did not.  With one process PreludeModern had always been loaded before them.  With several (YHS-1.42, the default) a
process may take GHC.TypeOrd first: its constructors then had no equalities, the unit in the cache said so, and a match
on `cmpNat`'s result was a type error from then on, until the cache was removed.

- Both import it.
- A constructor's equality without that class is an error now (EQUALITY-NEEDS-PRELUDE-MODERN), where it was dropped.  A
  process that works on a plan leaves such a unit to the first one, as it does for any error.
- No other library module is in this position: a script followed the imports of all that have GADTs, TypeFamilies,
  ConstraintKinds, QuantifiedConstraints, ImplicitParams or ApplicativeDo.
- The 746 compiled files of 94 modules and what they import, from one process and from three, have the same names in
  them, but for three units where the optimizer saw another module's definitions or did not (GHC.PrimOpsConc,
  Numeric.Natural, Control.Concurrent).

Found by `constructor-family-equalities` in the library image (YHS-1.44), whose modules four processes compile.

Tests: `tests/cache/type-equalities` (output from GHC 9.4.7), from an empty cache with four processes.
