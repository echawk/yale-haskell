# YHS-1.33: equalities of families in constructors' contexts

`data OrderingI a b where LTI :: Compare a b ~ 'LT => OrderingI a b`: the equality was read and dropped, as its left
side is no variable.  A match on LTI now gives it to the branch, as GHC does.

- A constructor's equalities whose sides are families' applications are kept and hold in the match's branch
  (`*equalities-under-givens*`, `join-family-equalities`); two given in different matches are not joined with each other.
- **A GADT branch that has another type than the match allows is an error** (`gadt-branch-type` in
  `tests/messages/cases/coercions.txt`).  It passed without a word before: `f :: T a -> a; f TInt = 'c'` made
  wrong code.  Branches that no value reaches (derived code's) are not checked (`impossible-match?`).
- `refine-ntype` looked a family up through its own equation without an end (T20922).

Tests: `language/constructor-family-equalities`, message case `gadt-branch-type`.
