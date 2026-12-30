# YHS-1.20: small programs in library styles

Small programs written the way popular libraries are (extensible effects, attoparsec's CPS
parser, van Laarhoven lenses, servant's routes, extensible records, recursion schemes, pipes,
logict, generics-sop, syb, typed interpreters) were run with GHC 9.4.7 and Yale Haskell.  What
differed:

- **A wrong value.**  A pattern synonym's fixity was used in patterns and not in expressions:
  with `infixr 5 :-`, `1 :- 2 :- 3` was `(1 :- 2) :- 3`.  Its builder has the fixity now
  (`import-export/ie-utils.mumble`), so an importing module has it too, in patterns as well,
  where the compiler stopped with an internal error.
- **Names that are not the Prelude's.**  `Ix` and its methods, `Array`, `Complex`, `:+` and
  `Ratio` were in scope without an import, and got in the way of another module's.  A program
  must import them (`unimported-core-name?`, `top/symbol-table.mumble`).
- **`f (Typed (SFun p r) g) = .. A g ..`**: a variable beside a GADT constructor in one pattern
  has the type that the constructor's match gives (`gadt-pattern-vars`,
  `type/existentials.mumble`).
- **An instance whose method's type has a variable of the instance's context only under a type
  family** (`fmt :: String -> Fun fs`) names the variable where the dictionary is made
  (`injective-tyvar-names`, `tdecl/instance.mumble`).
- **`Monad (t m)`, given by a quantified constraint, gives `Functor` and `Applicative`** there
  (`qc-head-gives?`, `type/mp-classes.mumble`).
- **A one-parameter class with a constraint family as superclass** (`class All Show xs =>
  AllShow xs`) as a part of another family's constraint: its evidence holds the superclass
  (`constraint-supers`).  And where a class's only instance is for every type, a type that a GADT's
  constructor hides has it (`only-instance-for-all`, `type/dictionary.mumble`).
- **`SomeException e` is an expression for any exception `e`**, as in `toException =
  SomeException`; it was one for the host's conditions only.  It is a pattern synonym over the
  constructor (`Control/Exception.hs`), and `displayException` of a `SomeException` is the
  exception's own.
- **Template Haskell**: `reifyInstances` and `isInstance` unify the types with the instances'
  heads, for classes with several parameters, instances at particular types, derived ones,
  instances for every type, and through type and constraint synonyms; `reify` gives type and data
  families with their instances, and classes' instances with their contexts; classes and `->`
  have their fixities.
- **`r \\ Sub Dict = r`** with `newtype a :- b = Sub (a => Dict b)` (constraints): a constructor
  pattern on a field whose type has a constraint is a view of the field
  (`view-constrained-fields`, `prec/scope.mumble`).
