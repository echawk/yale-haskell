# YHS-1.13 — type family instances that disagree, newtypes that hide a type

- **Status:** done
- **Branch:** ticket/YHS-1.13-family-overlap (on YHS-1.12)
- **Builder:** Claude
- **Date:** 2026-12-30

Two more ways to make two types one that were let through:

- `type instance F Int = Bool` and `type instance F Int = Char`.  The first one
  found was used.  The instances of an open family are compared now
  (`src/compiler/type/family-instances.mumble`): where the left sides have an instance in
  common, the right sides must be the same there.  A closed family's equations
  are tried in order, as before.  Compared are a module's instances with each
  other and with those it can see; two modules' that meet only in a third are
  not, which GHC does check.
- `newtype A = forall a. Show a => A [a]`: a newtype's constructor is erased, so
  there is nowhere to keep the dictionary.  The same for a hidden type without a
  class and for a GADT's result (`newtype E a where E :: Int -> E Int`).

Tests: `language/family-instances-overlap.hs` (against GHC's output),
`tests/messages/cases/type-declarations.txt`.
