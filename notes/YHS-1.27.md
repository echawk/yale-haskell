# YHS-1.27: `*` as a type, and quotes as written

- **`*` is a type** (StarIsType), the same as Data.Kind's `Type`: `Proxy *`, `forall (a :: *). ..`.  Typeable
  shows it, and type-level numbers, strings and characters, as GHC does.
- **`[d| .. |]` gives its names a number of their own** (`f_0`, `T_1`), type variables included, and its
  declarations in the order written, as GHC does.  Spliced at the top level they have their plain
  names, unless two would be the same (`visibleBinders`, `Language/Haskell/TH/YaleSplice.hs`); so
  have the declarations of `addTopDecls` that the splice itself does not mention.  Closed type
  families keep their equations, associated types and their defaults stay in the class or
  instance, constructors in GADT syntax stay in it, and `type role` is kept.
- **`do`, tuple sections, `e.field`, `(.a.b)` and `"abc"#` stay what they are in a quote**: `DoE`, `TupE`
  with a gap, `GetFieldE`, `ProjectionE`, `StringPrimL`.  `do` was its translation to `>>=`.
- **Names of base's own modules** are GHC's (`GHC.Internal.Data.Proxy.Proxy`, `*ghc-internal-modules*`,
  `derived/lift.mumble`), and the names that `lift` gives for `Just`, `Left` and so on are equal to
  `'Just`, `'Left`; `lift (Just x)` gave a name that was not.

Not yet as written in a quote: `mdo` and `rec`, view patterns, `'a'#`, unboxed tuples and sums, pragmas,
linear arrows, pattern synonym declarations (refused).  `reify` gives type variables their plain
names and no kinds.

Tests: `language/star-is-type`, `th/quotes-as-written`, `th/names-of-lift`; `th/decl-quotes`'
expected output has the numbers now.
