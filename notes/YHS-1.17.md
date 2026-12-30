# YHS-1.17: programs that never finished compiling, and wrong ones let through

GHC's `should_compile` and `should_fail` programs (`tools/conformance/ghc_should_fail.py`)
showed eight that the compiler never ended on, and 270 of 678 wrong ones that it took.

## Loops

- A class that is its own superclass's superclass at another type
  (UndecidableSuperClasses) gave constraints without end.  One turn and one more's are
  taken (`with-mp-mp-superclasses`, `util/signature.mumble`).
- A synonym whose expansion comes back to itself through a type family stops at a
  repetition or after 200 steps (`expand-ntype-synonym/seen`).
- `reduce-mp-type`, `reduce-with-reduced-args` and `propagate-instance-contexts` each had a
  round that changed nothing and started another.

T10318, T21515 and T15772 compile; T10592, T20996, T14579 and T14579b get an error
message; `arrowdo3` ends (107 s).  T15646, with the literal `1e123456789`, is left.
`YALE_HASKELL_BACKTRACE_AFTER=N` with `YALE_HASKELL_BACKTRACE_FRAMES=M` prints where a compile
is after N seconds; it found them.

On the way: an equation of a type family may match an application (`F (f a)`), a family that
gives a type constructor may be applied to more arguments, and `(f :: j -> k) a` in a type
keeps its `a`.

## Refused now, as in GHC

- **Type families.**  An equality about a family's application that nothing decides
  (`F a ~ Char` in `h :: a -> F a -> Char; h _ x = x`) is an error at a signature
  (`finish-family-equalities`, `type/type-decl.mumble`).  A closed family's equation is taken
  only when no earlier one could match (`compatible-equations?`).
- **`TypeError`**: a library's own message is shown, from an instance's context, a family or a
  signature (`custom-type-error`).
- **Instances**: a method's signature that is less general than the class's; two instances that
  disagree on what a functional dependency decides; a pattern as a method's definition;
  an associated type's default with too few or too many arguments.

A variable that `KnownNat`, `KnownSymbol` or `KnownChar` is about is no `Type`.  Two instances
told apart only by that (`KnownNat n => R n Integer`, `KnownSymbol n => R n String`) neither
disagree nor compete (`note-head-kinds`, `tdecl/instance.mumble`), also from another module.

A binding without a signature keeps a constraint for its use when a closer instance than the one
that matches could be for it then (`closer-instance-could-match?`): it took the
catch-all one before.

`from` of a list has `[]` as the first constructor and `:` as the second, as GHC does.

Tests: `language/family-application-patterns`, `bracketed-type-variable-applied`,
`instance-signatures-checked`, `closer-instance-left-open`, `instance-kinds-apart`,
`generic-constructor-order`; `tests/messages/cases/type-families.txt`.
