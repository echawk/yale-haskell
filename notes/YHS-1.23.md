# YHS-1.23: more programs in library styles

Programs in the style of foldl, conduit, fingertree, optparse-applicative, aeson's generic
encoding, async with STM, fused-effects and records with symbols for names run as with GHC 9.4.7.
What the others showed:

- **A wrong value.**  A data type whose constructors hold only dictionaries (`data G a where { G1
  :: Num a => G a; H :: G a }`) was taken for an enumeration, its constructors for numbers, and a
  match could take the wrong branch.  (`algdata-enum?`, `tdecl/alg-syn.mumble`.)
- **A constraint that a match gives was used outside the match**, in another clause or
  alternative.  The program was wrong and compiled to an internal error or to code that took a
  type for Integer.  It is refused where the constraint is missing
  (`pattern-local-given-params/in-scope`, `type/dictionary.mumble`), or-patterns' alternatives
  included (GHC's Or4).
- **An instance with an equality in its context and an applied type variable** (lucid's `f ~ HtmlT m
  a => Term [Attribute] (f -> HtmlT m a)` where the argument is a do block, `m ()`): it is chosen
  now, and says what the monad is (`could-unify-app-con`, `type/existentials.mumble`).
- **`type Sing k :: k -> Type`**: the kind of what the family is decides `k`, so `Sing k a` with
  `SDoor s` says that `k` is `DoorState`, as TypeFamilyDependencies would (singletons).  A kind
  variable that only a parameter's kind mentions (`SMaybe (m :: Maybe k)`) is still not a type
  here, and singletons' own `Sing` (no parameter but the kind) does not work.

Tests: `language/constraint-only-constructors`, `language/overloaded-html-writer`,
`language/kind-determined-family`; message `constraint-of-another-match`.
