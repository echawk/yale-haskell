# YHS-1.36: the kinds of type variables in reify

`reify` gave `data Fix f`, with the variable named by its text alone.  GHC gives `data Fix (f_0 :: * -> *)`, and code
that writes instances goes by the kind (which variables want `ToJSON a` in the context).

- The binders of data types, newtypes, synonyms and classes, and the foralls of functions, constructors and methods
  have their kinds (`reify-binders`).  An imported type's are those that `tdecl/kinds.mumble` found; those of the
  module whose splice runs are inferred from its declarations, which nothing has checked yet
  (`own-type-kinds`, `own-kind`).  A variable of any kind (Compose's) has none, where GHC writes `k_1`.
- Type variables have a number each (`a_0`), a declaration's, a forall's, an instance's (`numberVars`).
- A constructor's type has linear arrows, `a %1 -> Maybe a`; a GADT's constructor its own variables and result, where
  it had the declaration's; an existential one its context.
- **`reify ''Compose` gave the constructor** of that name where the type was meant (`reify-kept`).
- `reifyType ''StateT` gives a type constructor's kind.
- The module's own instances come last first, as in GHC.

Not yet: the kinds of type and data families' parameters and results, and those written in a signature that nothing
else shows (`data P (f :: Type -> Type) = P`), as the parser skips them.

Tests: `th/reify-kinds` (output from GHC 9.4.7).  The expected output of `th/reify`, `th/reify-own-class`,
`th/reify-prelude-type` and `th/reify-type-unqualified` is what GHC 9.4.7 prints now, but for the modules' names.
`th/ReifyTyconGen` matched a constructor's arrow as an ordinary one, which GHC refuses too.
