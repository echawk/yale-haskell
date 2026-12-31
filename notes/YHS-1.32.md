# YHS-1.32: a fourth batch of programs in library styles, first part

Programs in the style of freer-simple, servant, recursion-schemes, sized linear algebra, hedgehog and binary
were compared with GHC 9.4.7.  Three of the six ran as with GHC at once (after mistakes of their own were mended).

- **`newtype V a = V [a] deriving Traversable` was refused** since YHS-1.28 checks the methods of derived
  instances: under GeneralizedNewtypeDeriving (so with GHC2021) the instance is made from the field's,
  and `traverse` cannot be coerced.  GHC derives it as for a data type then; here the instance stays
  as it was, which does the same, and only `deriving newtype` is checked (`derive-instance`).
  The runs before the push missed it, as no test and none of the programs had such a newtype with
  GHC2021 on.
- **The type checker did not end** on a family whose equation uses the family itself under another one
  (`Elem e (a :<|> b) = Or (Elem e a) (Elem e b)`): comparing two equations reduced their results, which
  compared the equations.  They are compared as written, as in GHC (`*families-as-written?*`).
- **`(i + 1 <= n) =>`**: a comparison in a constraint may have arithmetic on its sides
  (`assertion-operator-position`, `parser/type-parser.mumble`).
- **`cmpNat`, `cmpSymbol`, `cmpChar`** and `OrderingI` in GHC.TypeLits and GHC.TypeNats (`GHC.TypeOrd` holds
  what they share with Data.Type.Ord).
- `lib/number-edges` compared the last digits of sin, cos and the like, which are the C library's and differ on
  GitHub's machine: 12 places now.

Not yet: an equality with a type family in a constructor's context (`LTI :: Compare a b ~ 'LT => ..`) says
nothing in a match on it, so `pick :: OrderingI a b -> Pick (Compare a b)` is refused.

Tests: `language/derive-newtype-traversable`, `language/type-comparison-constraints`.
