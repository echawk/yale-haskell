# YHS-1.15 — right programs that were refused

- **Status:** done
- **Branch:** ticket/YHS-1.15-should-compile (from ng)
- **Builder:** Claude
- **Date:** 2026-12-30

GHC's testsuite has about 3,000 programs that are only compiled
(`*/should_compile`).  `tools/conformance/ghc_should_fail.py --right` compiles
them here and with GHC 9.4.7 and lists the ones GHC accepts and Yale Haskell
refuses.  Of 2,737 such programs 2,349 were accepted at first and 2,519 are now.  The ones left are listed by kind below.

What was refused, or went wrong:

- **Fields in GADT syntax.**  `newtype N a b where Fn :: (forall x. f x -> g x)
  -> N f g`: the constructor's variables are renamed to the type's, but not in a
  polymorphic field (`rename-type-tyvars`, `forall-type-apart`).  Results written
  with a synonym (`type ST = SBool 'True; STrue :: ST`), kind synonyms, records
  with foralls, `C :: a -> (b -> T a)`.
- **Constraints given by a match.**  A second clause's `Show o` was refused where
  the first clause's constructor gave another one; constraints on an application
  (`Monad (t m)`) and superclasses of a multi-parameter constraint are given too.
- **Equalities in a constructor's context**, `EQUAL :: x ~ y => EQUAL x y` and
  `Pair :: p ~ (a, b) => a -> b -> Pair p`, are the constructor's result
  (`apply-constr-equalities`).  Not in a type with a derived Functor, Foldable or
  Traversable, whose fields are folded as they are written.
- **`import Prelude hiding (Monad(..))`** did not hide `>>=`, `>>` and `return`:
  a module's own were ambiguous (`prelude-spec-names`).  `Functor(..)` hides `<$`.
- **Several derived instances of one type**: `deriving instance Show (Foo [])`
  beside `Show (Foo Maybe)`.  Data for a type's fixpoint.  Functor of a field
  `P x a` needs what `Functor (P x)` does.
- **Superclasses decide types.**  With `class a ~ Int => D a`, or `class C1 a b =>
  C2 a b` and a functional dependency of C1, a type that nothing else decides is
  what the superclass says (`improve-by-superclasses`).  A binding's own type
  variables are left general.
- **Polymorphism**: `\ (x :: forall a. a -> a) -> ..`, and a lambda that is a
  branch of `if` or `case` where the signature has a polymorphic argument.
- **Implicit parameters** of a top-level function without a signature are its
  constraint: `f () = ?x + 1`.
- **Pattern synonyms** with fields: `P {..}` as a pattern and an expression,
  `C {f = x}` on the right of `=`, a field exported with a type, bundling with a
  data family; `() => b ~ Bool => Exp b`; literals under OverloadedLists.
- **Arrow notation**: commands applied to arguments, `case` and `\case` commands
  with them, `>-`, blocks in `(| |)`.  Control.Arrow need not be imported.
- **Comprehensions**: `then group` twice, `let` after `then`; parallel branches of
  a monad comprehension.
- **Type applications** to constructors, `[] @Int`, `(f @T x) @U`.
- **Syntax**: contexts in every form GHC takes, empty blocks, `forall {k}.`,
  explicit braces, kinds in class heads and family equations, `type` namespaces,
  promotion ticks, subscript letters, `` (`f` g . h) ``, `import {-# SOURCE #-}
  qualified M`.
- Deriving for data family instances, `deriving via` a type constructor,
  polytypes inside type synonyms, foreign imports through a polymorphic newtype.

Left, by kind (most first): types that compute with kinds, unlifted and
representation-polymorphic types; type families that need given equations to be
used in both directions; quantified constraints with equalities; classes that
are their own superclasses; LiberalTypeSynonyms; `~` and `*` as names of a
program's own types; programs GHC accepts only with warnings that defer an error.

`tests/messages`: `proc-without-arrow` is gone, since GHC takes that program and
so does Yale Haskell now; `gadt-result` points at the constructor.

Also: quantified constraints in a constructor's context are given by a match;
six warnings of the Lisp compiler about the compiler itself are gone, and with them
two functions of one name (`ntype-symbol-string`).

Seen and left for another ticket: `throwTo` between two threads hangs now and
then (GHC's throwto002), in YHS-1.14 too; six programs on which the type checker
does not finish in 30 s (T10592, T15646, T20996, T21515, T10318, T14579).

Tests: 29 under `tests/haskell98`, all against GHC's output (`git diff --stat` of
this branch lists them).
