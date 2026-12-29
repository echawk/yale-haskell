# YHS-3.20 — Implicit parameters bound more than once in a definition

- **Status:** done
- **Branch:** ticket/YHS-3.19-applicative-do (on YHS-3.19)
- **Builder:** Claude
- **Date:** 2026-12-29

Two uses of `foo :: (?x :: [a]) => ..` under two `let ?x = ..` in one definition had to agree on `a`: the class IP's functional dependency was applied between the two wanted constraints. It is only between those under the same binding now (`implicit-parameter-binding`, `type/mp-classes.mumble`). GHC's tcrun023.

`f y = e where ?x = d` was an internal error; it is `let ?x = d in e` (`where-implicit-parameters`, `prec/scope.mumble`), where the definition has no guards. `GHC.Classes` exports `IP(..)` (GHC's T18627).
