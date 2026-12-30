# YHS-1.28: roles

`type role T nominal` was read and dropped, and `coerce` took `Set Int` for `Set Age`, whose order may be
another.  Now each parameter of a type has a role (`type/roles.mumble`): what the fields say, by a
fixed point over the types that mention each other, or what an annotation says.

- **`coerce`** (`types-apart?`, `type/coercions.mumble`): a nominal parameter must be the same type, a
  representational one a newtype apart, a phantom one may be any.  What a type variable is applied
  to (`g Int`, `g Age`) must be the same, unless something given says otherwise.  A newtype is seen
  through only where its constructor is in scope.  The message says which of these it was.
- **Derived instances** of a newtype, by its field's or with `deriving via`: every method is coerced at its
  own type, and refused where that cannot be (`members :: Set a`, `traverse`, a method whose type
  has a type family that differs).
- **Annotations** are checked: the type is this module's data type, newtype or class; one annotation
  each; as many roles as parameters; none weaker than the constructors allow; a class's nominal
  unless IncoherentInstances.
- The library's `Set`, `Map`, `HashMap`, `HashSet`, `Array`, `ST`, `STRef` and the mutable arrays have the
  roles they have in GHC's packages.

As before, only what is surely wrong is refused: where a constraint or a GADT's match is given, or a
type is still undecided, coerce is let through.  Classes with several parameters are not checked
when derived.

90 small cases were compared with GHC 9.4.7; they agree but for one, which GHC refuses because a type is
ambiguous.

Test: `language/roles-kept`; messages `coerce-nominal-parameters`, `coerce-constructor-not-imported`,
`derived-method-not-coercible`, `role-annotations`, `role-misspelt`.
