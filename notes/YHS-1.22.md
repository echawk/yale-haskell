# YHS-1.22: a class passed as an argument, matched on

`data Dict c a where Dict :: c a => Dict c a` with a known class for `c`: a match on
`Dict :: Dict Ord a` gave `Ord a` where the wanted type was known at once, and otherwise not.

- `g Dict = show`, `g :: Dict Show a -> a -> String`: the type variable of `show` meets `a` only when
  the clause is compared with the signature, after the match.  `pending-placeholder-given?`
  (`type/mp-classes.mumble`) looked at dictionaries that wait, and not at methods that do.
- `Eq a` wanted, `Ord a` given: a class that the match gives by a subclass was still asked of the
  signature (`given-or-superclass?`, `type/unify.mumble`).
- `Applicative f` and `Functor f` wanted, `Monad f` given: our `Monad` has no such superclasses,
  and what makes up for it (`qc-head-gives?`) was not used here.
- A constraint family that is applied to the class variable itself (barbies' `AllB c Inner`, which
  is `(c Bool, c ())`): each part is looked for in what is given (`cfam-dict-exp`).

Tests: `language/class-argument-givens`, `language/higher-kinded-records`.
