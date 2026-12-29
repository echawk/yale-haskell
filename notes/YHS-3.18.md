# YHS-3.18 — a signature's constraint at the type a GADT match makes of its variable

- **Status:** done
- **Branch:** ticket/YHS-3.18-gadt-givens (on YHS-6.10)
- **Builder:** Claude
- **Date:** 2026-12-29

`g :: Read b => G b -> String -> b; g (MkG n) s = n : read s`, with `MkG :: Num a => a -> G [a]`, needs `Read [a]`. The instance would want `Read a`, which nothing gives; `Read b` is given and `b` is `[a]` there. The type checker accepts the constraint at such a type while the body is typed, and the search for the dictionary finds the variable's (`gadt-given-tyvar` in `type/existentials.mumble`). GHC's tcrun039.

What nothing gives is reported when the dictionary is looked for, as NO-DICTIONARY, no longer worded as an internal error.

Not done: the same where the variable's parts are only known through a pattern on another argument, `sh (P a b) (x, y) q = show ((x, y) < q)` with `(Show a, Ord a) => Ty a -> a -> a -> String` (AMBIGUOUS-TYPE).

Also: a constructor has only the part of a datatype context that is on variables of its fields (`data Ord k => Tree k d = None | Node ..`: None has none), as the Report's 4.2.1 and GHC have it; every constructor had the whole of it, and `datatype-context-enforced` expected that of a nullary one. GHC's tcrun029.
