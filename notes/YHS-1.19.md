# YHS-1.19: constraints as types, and arithmetic in types

GHC's tests that still failed were gone through once more (`typecheck`, `simplCore`,
`polykinds`, `deriving`, `programs`).  What came of it:

- **A wrong value.**  `sh :: All Show xs => NP xs -> [String]`, recursive over a list of values of
  different types, passed its own dictionaries on for the rest of the list, so that `True` was
  shown as a character.  A constraint wanted at the type variables of a matched constructor
  is no longer taken from the one given for the whole (`gadt-index-tyvar?`).
- **Constraint families as superclasses** (`class AllF c xs => All c xs`, sop-core's).  A class's
  dictionary does not hold its multi-parameter superclasses; a signature has them as constraints
  of their own.  A part of a constraint family's tuple, or what a constraint variable stands
  for, had nowhere to keep them.  Its evidence is now the dictionary together with the
  superclasses' (`constraint-evidence`, taken apart by `cfam-find-in-class`,
  `type/mp-classes.mumble`).
- **A class as an argument**: `one @Show show 'c'` with `one :: forall c x. c x => (forall a. c a
  => a -> String) -> x -> String`, where only constraints mention `c`
  (`link-instance-tyvars`, `type/polytypes.mumble`), and a class applied to some of its
  arguments, `All (All f)` (`resolve-tycon`).  A class applied to all of them is an error as a
  function's argument too.
- **Arithmetic in types** decides its arguments where its result is known: `x + 3 ~ 5` makes `x`
  2, `n + 1 ~ m + 1` makes `n` `m`; `*`, `-`, `^`, `AppendSymbol` and `CmpNat a b ~ 'EQ` too
  (`improve-literal-family`, `type/unify.mumble`).
- `C m ~ (,)`, given, decides `C m a b`.  YHS-1.17 refused right programs for the lack of it.
- What a polymorphic argument's type gives reaches the context of an instance used in it.
- An instance's head may have a data family's application at an earlier argument's variable
  (`EmbedAsChild m (Child m)`), and a synonym in a head counts as what it stands for when the
  closest instance is chosen (`C String` before `C [a]`).
- A derived `Read` reads MagicHash field names.

Tests: `language/constraint-family-superclass`, `class-as-argument`, `type-arithmetic-backwards`,
`given-equality-partial-family`, `polymorphic-argument-instance-context`,
`data-family-in-instance-head`, `field-of-typed-record`, `read-hash-fields`; two cases in
`tests/messages/cases/type-families.txt`.

Left: T3731 and its kin, where an instance's dictionary needs itself through a superclass
(`<<loop>>`: dictionaries are passed evaluated); T3591 (two instances that lead to each
other), T5315; a class that is its own superclass through a constraint family that does not take the
class as an argument (`class AllF xs => All xs`) is refused; threads that wait on something no
one can reach are found only when every thread waits; the names Template Haskell prints for a
quoted declaration are the plain ones (`f`, GHC's are `f_0`).
