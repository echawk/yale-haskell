# YHS-1.30: withDict, and constraints on types without variables

What changed:

- `withDict @(Given a)` with a signature's type variable: the constraint variable's constraint now gives
  a one-parameter class at a type variable too, not only at a type (mp-classes.mumble).
- A signature's constraint on a type without variables (`Given Int =>`, `Given String =>`) counts for the
  binding's body even where the signature has no scoped type variables (`closed-ntype?`,
  `scoped-signature-givens`), and a given type's synonym is expanded before it is compared.
- The bindings and annotated expressions inside see it as well: `with-enclosing-givens` (type-decl.mumble)
  keeps the enclosing signatures' constraints while an inner binding is checked, and a class wanted at such
  a type with no instance is left for the enclosing binding (`enclosing-given-at?`, dictionary.mumble)
  instead of being an error.
- `Show SomeNat` prints the number alone, as GHC does.
- `value-dictionary-class?` no longer stops on a class whose method's signature was an error.

Tests: language/with-dict-libraries (reflection's, singletons' and Given's style), language/given-at-a-type.
GHC's th/T16646 passes.

Known: where two constraints `Given Int` are in scope at once, one inside the other, the inner one is taken;
GHC 9.4.7 took the outer one in the case tried.
