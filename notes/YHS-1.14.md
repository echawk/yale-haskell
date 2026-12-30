# YHS-1.14 — types that instances, matches and kinds decide

- **Status:** done
- **Branch:** ticket/YHS-1.14-inference-leftovers (on YHS-1.13)
- **Builder:** Claude
- **Date:** 2026-12-30

Started from GHC's test programs that still fail, then from small programs
written in the styles of well-known libraries and compared with GHC (typed
heterogeneous lists, typed interpreters, an API description as servant's, open
unions, van Laarhoven lenses, the mtl stack).  What right programs were refused
for, or went wrong in:

- **An instance's context at a refined type.**  `instance (Show t, Show (HList
  ts)) => Show (HList (t ': ts))`, matched as `x :& xs`: `Show (HList ts1)` is
  wanted and `Show (HList ts)` given, and the match makes `ts1` and `ts` one.
  The search for a given constraint compares types at the matches' equations
  now, for one-parameter and multi-parameter classes (`given-type-dict-params`,
  `find-mp-param/gadt`).
- **A family's application at a refined type.**  `show (x :: Den t)` where `SInt
  :: STy 'TInt` was matched at `STy t` (`gadt-refined-type`).
- **Equality superclasses** of a one-parameter class, and with a family's
  application on either side: `class (Elem c ~ Int) => IntBag c` says what `Elem
  c` is wherever `IntBag c` is given (`equality-class-givens`).  A
  multi-parameter class had `v ~ t` with `v` a parameter only.
- **Instances told apart by kind.**  `Server (s :> r)` with `KnownSymbol s` and
  `Server (Capture a :> r)` do not overlap.  YHS-1.13 refused such a pair as
  contradicting each other, and before it the first one was used for both.  A
  type variable in an equation has a kind now where a signature, `(s ::
  Symbol)`, or the instance's context, `KnownSymbol s`, says it: Symbol, Nat,
  Char or Type.  The same for instances of a class at a variable, `C (n :: Nat)`
  and `C (s :: Symbol)`.
- **`instance a ~ T => C a`**, C's only instance: an unknown type in C is T, as in
  `s (read "3")`.  (Such an instance is kept as `C T`.)
- **`let f :: Num a => a -> a; !f = e`** gave a program that crashed: the
  signature was dropped with a warning and `f` used at two types.  A strict
  binding of a variable with a signature is an ordinary one now, evaluated first
  when it has no context.
- **Implicit parameters**: the type of `?x` under `let ?x = e` is known before
  the binding around is generalized.
- **`3#`, `3.0#` and `3.0##`** are of type Int, Float and Double; they were
  literals of any number type.
- **Qualified operators in types**: `n T.+ 1`, `a E.:~: b`.
- **Extensions without the modern Prelude**: ImplicitParams, ApplicativeDo,
  QuantifiedConstraints and `a ~ b` use its classes.  Without `--modern-prelude`
  or `--ghc2021` they crashed the compiler or were refused; the module that has
  the classes is loaded for them now, as GHC.Exts is for MagicHash.
- **A quasi-quote in a pattern synonym**, `pattern P = [q|..|]`, builds too.

Left: a class's method whose type depends on the kind of its parameter (`Demote
k` of singletons); `f :: () -> ((?x :: Int) => Int)`, whose `?x` GHC takes from
the call (IPRun); T1735's class with a cycle through a catch-all instance.

Tests: `language/gadt-typed-lists`, `gadt-typed-interpreter`,
`gadt-typed-records`, `gadt-given-instances`, `equality-superclasses`,
`strict-binding-signatures`, `qualified-type-operators`, `kinded-instances`,
`api-description`, `instance-equality-type`, `extensions-without-modern-prelude`,
`quantified-constraints-haskell98`, `th/quasi-quote-pattern-synonym` (all
against GHC's output).
