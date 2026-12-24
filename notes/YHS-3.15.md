# YHS-3.15 — Types: equalities, constraints as types, associated defaults

- **Status:** done
- **Branch:** ticket/YHS-3.15-types
- **Builder:** Claude
- **Date:** 2026-12-24

The type system was the largest group of real gaps after YHS-3.14.  The features came from GHC's `typecheck`, `dmdanal`, `generics` and `indexed-types` programs that failed, and from small programs written for each and run through GHC 9.4.7 (`-XGHC2021`).

## What changed

**Matches on type equalities** (`type/existentials.mumble`)
- `*gadt-index-refinements*` (the scrutinee's type and the constructor's result, for each match around an expression) gives `gadt-refinement-env`: bindings of the signature's variables.  `soft-unify-refined` relates a use's type to its declared one under them, when it would fail without.  Every recorder of a soft use keeps the refinements that held there.
- `do { Refl <- e; .. }` (a lambda's pattern) and pattern guards refine what follows, as `case` does.

**Constraints as types** (`util/signature.mumble`, `tdecl/alg-syn.mumble`, `type/mp-classes.mumble`)
- `constraint-argument`: a class applied to types, as an argument or a type application, is the class literal that constraint families already used.
- `constr` has an `exist-mcontext`: a constructor may carry any constraint.
- GHC.Magic.Dict's `withDict`: a one-method class's dictionary is its method.  It does not check that the type is the method's.

**Associated types' defaults** (`parser/decl-parser.mumble`, `tdecl/alg-syn.mumble`)
- They were parsed and dropped.  A default is kept on the family (`assoc-default`, in interfaces too) and becomes an equation for each instance that gives none.

**DeriveAnyClass** (`derived/anyclass.mumble`, new)
- The instance's context is what is left of the default signatures' and superclasses' constraints on the type's parameters after the instances' contexts have solved them, repeated until no context grows.  Before, it was empty, so a type with parameters could not derive most classes.
- A standalone `deriving anyclass instance ctx => ..` has the context it declares.

**The rest**
- `Type.Reflection`: `App`, `Fun`, `Con`, `Con'`, `TypeRep`, `withTypeable`.
- `k @Int` where `k` is a parameter of polymorphic type; `F (a -> b) ~ t` inside a context's parentheses; `bar :: C Int => ..` without the instance; a method's own constraint on the class's variable at an instance type; a superclass met by an instance for every type.
- Errors print `Dict (Show Int)`, `42`, `"ab"`, `'[Int, Bool]` rather than how these are represented.  A class missing at a type variable that was seen only while dictionaries were placed is an ordinary error, not an internal one.

**Two compilers at once, on ECL** (`csys/unit-cache.mumble`)
- ECL's `probe-file` signals an error when the file goes away meanwhile, and its `open` does not create a file exclusively, so a unit's lock could stop a second process or be taken by both.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Each feature has a test whose output is GHC's | yes | 16 new tests under `language/`, 2 under `errors/`; outputs from GHC 9.4.7 (the errors' text is this compiler's) |
| 2 | Nothing that passed fails | yes | see the review |

## Known gaps / follow-ups
- Those added to section 4 of doc/plans/GHC-EXTENSIONS.md.
- A quote of a class with an associated type's default leaves the default out.
- A TypeRep has no kinds: `Proxy * Int` shows as `Proxy Int`, and `Con'` gives no kind arguments.
- `withDict` does not check its method type.
