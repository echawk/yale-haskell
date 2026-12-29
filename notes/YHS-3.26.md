# YHS-3.26 — odds and ends that GHC's test programs show

- **Status:** done
- **Branch:** ticket/YHS-3.26-ghc-odds (on YHS-6.12)
- **Builder:** Claude
- **Date:** 2026-12-29

- **Derived instances of constructors with a context.** `deriving instance Show (E a)`, `Eq`, `Ord`, `Functor`, `Foldable` and `Traversable` for a type with existential constructors, or a GADT's with a class context, gave a type error: the generated patterns had a variable for the hidden dictionary too (`con-visible-types`, `con-visible-arity` in `derived/ast-builders.mumble`).
- **Foldable of a GADT.** The fields of `HK1 :: f a -> HK f (f a)` are not folded over, as its result's last argument is not a variable; a constructor with variables of its own names has them looked for under those (`con-gadt-last-tyvar`).
- **A superclass that the context gives.** `instance Base (P t) => Parsing (P t)`, where `Base` has an instance for one `P Local`: the superclass's dictionary was that instance's, and a type error. The given one is used, or the instance the type chooses.
- **`class Sat (ctx a) => Data ctx a`** at `Data T a`, `T` a type constructor declared later or without its argument, was reported as `T` with too few arguments.
- **The same class's method with a polymorphic argument**, `gmap :: (forall d. Data ctx d => d -> r) -> ..`: in an instance at `ctx = T`, the superclass's dictionary was passed twice, and the program used one value for another. `T a` and `T` applied to `a` counted as two types (`instantiate-mp-super-template`).
- **`instance (Data T t, Show t) => Xml t`**, for every type: what its context implies (`Sat (T t)`) was a parameter of its dictionary and passed by no use (`set-instance-mcontext`, now for these instances too).
- **`fromEnum`** of a `Word`, `Word64` or `Natural` past GHC's `Int` is an error, as in base; it wrapped round.
- **Or-patterns** may hold views, `(((== a) -> True); (show -> "8"))`, in parentheses, and may stand before `<-` in a `do`.
- **`_ =>` and `(Show a, _) =>`** in a partial signature.
- **Symbols beyond ASCII** in an operator's name: `lex`, and so a derived `Read`, takes them (it stopped at the first), and U+203F and its like count.
- **`@'Lifted`**, a ticked constructor as a type argument, without `DataKinds`.

Tests: `language/derived-existential`, `language/given-over-instance`, `language/superclass-at-applied-constructor`, `language/catch-all-instance-implied-context`, `language/wildcard-context` and `lib/read-unicode-operators` against GHC; `language/or-patterns-views`, whose extension GHC 9.4 does not have, by hand from the proposal's rules.

GHC's testsuite: 872 of 1,054 in a whole run, from 864 at YHS-3.24; T6117, which failed in that run, and T20291 pass since, run alone. New: overloadedrecfldsrun04 and T19819 (YHS-3.25), Or5, OrPatStrictness, T11535, T10447 and T17744; threadstatus-9333 and ffi020 depend on timing.

Left: a type synonym for a class applied to fewer types than it has (`type All2 f = All (All f)`, T13750), and T1735, whose `gmapQ p (toXmlD dict) x` is still refused.
