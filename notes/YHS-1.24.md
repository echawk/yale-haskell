# YHS-1.24: methods at type arguments, and superclasses that may be the class

- **A method used at a type argument (`gf @f`) could take its dictionaries in the wrong order**, and
  the program stopped with a memory fault or another value's type.  `class G f r a | f r -> a where
  gf :: Functor g => (a -> g a) -> r -> g r`, whose type leaves out `f`: in the instance's dictionary
  the instance's own constraint `G f r a` was not recognised, as nothing tied its `f`, and it became
  one of the method's (`tie-ambiguous-tyvars`, `type/expression-typechecking.mumble`;
  `find-only-mp-param`, `type/mp-classes.mumble`).  generic-lens' `HasField'` is written so.
  Not yet: the same for a one-parameter class (`instance KnownSymbol s => Nm s` with `nm ::
  Applicative g => Int -> g String`), which is refused as ambiguous.
- **An instance whose context gives a class only by way of two superclasses** (`class Show a => D c a`;
  `class D Int a => Xm a`; `instance Xm t => S (XD t)`: `Show t`) had a dictionary with one parameter
  more than its uses passed, and the program read a value as another type.  The instance's context
  is completed from what is found, not from what is written (`set-instance-mcontext`,
  `tdecl/instance.mumble`).  GHC's T1735 is such a program; it stops now because a dictionary of a class
  with one method, `Sat (XmlD t)`, is its own superclass's superclass, and our dictionaries are
  passed evaluated.
- **`class F a => C a b`, `F` a type family, and `class c a => D c a`** need
  UndecidableSuperClasses, as in GHC (`check-superclass-heads`, `tdecl/class.mumble`).
- **Right signatures that YHS-1.21 refused** (six of GHC's own programs): an equality superclass
  of any form (`Repr Value i ~ Value ir`) decides its types; so do the constraints of a polymorphic
  argument, what an equality at a type family mentions, and a kind variable (`forall k (a :: k).
  Typeable k => Proxy a -> ..`) is no type to decide.  This is less strict than GHC in places.

Tests: `language/generic-lens-fields`, `language/ambiguous-method-own-constraint`,
`language/superclass-of-superclass-context`; message
`undecidable-superclass`.
