# YHS-3.19 — ApplicativeDo's grouping of statements

- **Status:** done
- **Branch:** ticket/YHS-3.19-applicative-do (on YHS-3.18)
- **Builder:** Claude
- **Date:** 2026-12-29

A `do` block under ApplicativeDo was combined with `<*>` only when none of its statements used another's variable and it had no `let`; any other was all `>>=`. It is made a tree now, as GHC's renamer makes it without `-foptimal-applicative-do` (`applicative-do` and after it in `prec/scope.mumble`): independent parts side by side, a part whose statements depend on each other inside its own, `join` where the last statement is no `pure e`, and a statement with a strict pattern kept before those after it.

GHC's ado001, ado011 and T13875 pass. `language/applicative-do` prints the structure of eight blocks, and has types that are no Monad; the output is GHC's.

Differences: a name bound twice in the block makes it all `>>=`. The search for the best tree (`-foptimal-applicative-do`, GHC's ado-optimal) is not done.
