# YHS-1.35: GHC's tests that still fail, a fourth time

- **A loop over the state token was taken for an endless one**: `go s = case atomically# inc s of (# s1, _ #) -> go s1`
  does its work at every turn and ends by an exception, but its call was replaced by `<<loop>>`
  (`state-token-function?`, `backend/strictness.mumble`).  UnliftedTVar2.
- **A class of several types given by a constructor's match** was looked for under its own type variables only:
  `W1 :: C p l => W (Next p) l` matched where `n` is `Next p1` gives `C p1 l` now, also where the type is a family's
  application that the match decides (`find-mp-param/gadt`, `same-ntype?`).  T5315.
- **`Comp to m a b` with `(c, d)`**, a family applied to more than its arity against a constructor's application:
  the types beyond the arity pair up at once, as in GHC (`unify-over-applied-family`).  MonoidsTF.
- **`instance d ~ Either d' s => Ancestor a d`** beside `Ancestor a a`: it was taken for a `d` not known yet, which
  then needed itself without end.  An instance whose equalities bind the wanted types waits while another could
  still be meant, and the closer of two is told by the heads as written (`may-yet-match?`,
  `instance-head-as-written`).  T3591.

Tests: `language/{state-token-loops,given-class-of-refined-types,composed-monoids,overlapping-instance-waits}`.
