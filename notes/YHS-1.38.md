# YHS-1.38: programs around the faults of YHS-1.37

Seven programs around instances' constraints and user monads in transformers.  Found:

- **Wrong code for a class whose superclass is at a larger type** (`class (Ds (Maybe a), Show a) => Both a`), in an
  instance whose own constraints include it (`instance (Both a, Ds a) => Both [a]`): a memory fault at run time.  The
  dictionary's signature has the superclass as a parameter and `Ds (Maybe a)` was taken apart where it is used.
  `reduce-instance-context` adds the superclasses again after it has reduced the constraints, as the signature does.
- `default nm :: (c ~ [E c]) => ..`, an equality that says what the class's variable is by way of itself, was dropped,
  and the default method then refused.  It is read as `c ~ [x], E c ~ x` (`unfold-circular-equality`).

Tests (output from GHC 9.4.7): `language/class-at-a-larger-type`, `default-signature-circular`,
`own-classes-through-transformers`, `superclasses-at-types`.
