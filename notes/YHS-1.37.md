# YHS-1.37: a fifth batch of programs in library styles, and two real libraries

Six programs in the styles of popular libraries, then fgl (28 modules, with a driver of our own) and atp-haskell
(9,300 lines, with its own 136 tests), each compared with GHC 9.4.7.  fgl gave GHC's output at once; atp-haskell
showed most of what follows, and all of its tests pass now.

Wrong code:

- **An instance's constraint that another instance takes apart.**  In `instance Show (Maybe a) => Sh (B a)` the
  dictionary's signature had `Show a` and each use passed what the instance says, `Show (Maybe a)`.
  `reduce-instance-contexts` (`tdecl/instance.mumble`) takes the constraints apart once all the instances are known.
- **`fail` in the library's transformers was the Haskell 98 Monad's**, so that `fail "x" :: StateT s M a` ended in an
  error where a program's own `MonadFail M` says what to do.  `monadfail-fail-module?` looked at the module's imports,
  which are empty by the time the instances' bodies are resolved; the symbol table says it now.
- A quantified superclass in an instance's context (`(forall a. Show (f a)) =>`, twice by way of two superclasses)
  was two dictionaries where it was defined and one where it was used.

Refused, though right:

- `v ~ F a` in a signature's context scopes `v` as `F a` in the body (`scoped-signature-instance`).
- `instance (At a, v ~ V a) => P (Q v a)`, an equality on a variable of the head.
- Two types equal by more than one given equality (`V q ~ T q`, a superclass's, and `V q ~ S f`), and two
  applications of a family whose arguments are (`equal-by-givens?`).
- A family application that reduces inside another that does not, in a type constructor's arguments too
  (`reduce-with-reduced-args`): `TermOf (AtomOf (L (AtomOf f)))`.
- A pattern whose variables have signatures with contexts, under `NoMonomorphismRestriction`
  (`split-signed-patterns`): `inc, dec :: Num a => a -> a; (inc, dec) = ..`.  Each is a case on a hidden variable.
- `instance Num T` beside an instance `Show T` that wants more than it gives.

Also, `reifyFixity` of a type with its constructor's name gives the constructor's, as before YHS-1.36
(GHC's `th/T10704`).

Not done: a pattern whose variables have no signatures is still monomorphic under `NoMonomorphismRestriction`.

Tests (output from GHC 9.4.7): `language/quantified-superclass-in-instance`, `products-of-functors`,
`num-without-superclasses`, `logic-and-validation`, `instance-context-taken-apart`, `fail-in-transformers`,
`scoped-signature-equalities`, `given-equalities-two-steps`, `given-equalities-in-arguments`,
`scoped-names-that-are-types`, `family-argument-reduced`, `overloaded-pattern-signatures`.
