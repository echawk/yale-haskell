# YHS-1.21: signatures that decide nothing

`f :: Show a => Int` can never be used: no use of `f` says what `a` is.  GHC refuses the signature;
Yale Haskell accepted it and complained at the use, or never.  Now a signature, a class's method
and a data constructor's type are refused where a constraint (`Show a`) or a type family's argument
(`F a -> Int`) has a variable that nothing decides.

`check-signature-ambiguity` (`util/signature.mumble`) starts from the variables of the type that a
use can see (`injective-tyvar-names`: not those under a type family only) and adds what follows from
them, until nothing is new:

- a functional dependency of a constraint's class, or of a superclass, whose left side is decided;
- an equality with one side decided;
- a constraint's own superclass equalities.

What is left over in a constraint or under a family is ambiguous.  Not checked: programs with
AllowAmbiguousTypes or RequiredTypeArguments (there a use can say it: `f @Int`), our own library, and
signatures with a gap.  A class's methods are checked with the class's own constraint; constructors'
types wait until the classes' functional dependencies are known (`check-constructor-ambiguities`,
`tdecl/alg-syn.mumble`).

Two things keep it from refusing right programs.  A family with an equation for what is there is
reduced first (`Fact C f` is `LabelMap f`, which decides `f`), and arguments beyond the family's own
(`Mutable v s a`, a family of one parameter) are ordinary ones.  A signature inside a definition may
name type variables that are in scope there, so only the variables of its own `forall` are checked.

Two of our tests were wrong programs that GHC refuses, `gadt-refined-family` and `ghc2024-flag`;
they have AllowAmbiguousTypes now, with which GHC gives the output they expect.

Also: a Template Haskell quote may have a pattern splice (`do { $(varP n) <- e; .. }`,
`\(x, $p) -> ..`, `[p| (Just $p, _) |]`).  The parser did not see a pattern there, and a quote with
one stopped the compiler.

Tests: `language/decided-signatures`, `th/pattern-splices-in-statements`; messages
`ambiguous-constraint`, `ambiguous-family-argument`, `ambiguous-constructor`, `ambiguous-method`.
