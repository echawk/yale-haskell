# YHS-1.34: a fourth batch of programs in library styles, second part

Eleven more programs (typed compilers, transformers of one's own, streaming in the style of pipes, schemas from
metadata, records by label and others), compared with GHC 9.4.7.  What they showed:

- **A failed pattern in a do block ignored the monad's own `fail`**: it called the failure of the Prelude.  In
  modules with MonadFail it calls the instance's, and so do the filters of monad comprehensions
  (`failure-function`, `prec/scope.mumble`).
- **A class default of a method whose type does not mention the class's type** (`name :: String` with
  AllowAmbiguousTypes) was used at no type in particular (`default-method-ref`, `tdecl/instance.mumble`).
- **`@t` arguments** of kinds and families made from metadata (`type-argument->ntype`).
- **`instance (t ~ t') => Has l ((l := t) : r) t'`**, whose head has `l` twice: an undecided `l` was made the
  `"name"` it was compared with, and a wrong type was reported.  A head's repeated variable must match now, and only
  what the equality says is made equal (`instance-general-types`).
- **`instance l ~ k => IsLabel l (Label k)`** gave `k` only when the constraint was solved, after the functional
  dependencies had been looked at, so `field #boss . field #name` was refused.  It takes part in the improvement now
  (`improve-by-instance-head`).
- A warning of the Lisp compiler about dead code in a match on another constructor is not shown
  (`other-constructor-warning?`).

More lenient than GHC: an instance whose head has a kind still undecided is taken (`mk @B` at `N l` with `l` of no
known kind); GHC calls it ambiguous.

Tests: `language/{do-block-fail,typed-compiler,own-transformers,default-of-ambiguous-method,schema-from-metadata,
records-by-label,bidirectional-streams}`.

`language/or-patterns-views` had a statement `(LT; EQ; GT) <- n` in a `Monad m` block.  GHC calls an or-pattern
irrefutable only when one of its alternatives is (as I know its source: the GHC here, 9.4.7, has no OrPatterns), so this one wants MonadFail;
the test has `(LT; EQ; _)` now, and such a pattern needs no MonadFail (`or-pattern`).
