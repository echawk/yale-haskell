# YHS-1.8 — Why an instance cannot be derived

- **Status:** done
- **Branch:** ticket/YHS-1.8-deriving-messages (on YHS-3.23)
- **Builder:** Claude
- **Date:** 2026-12-29

`error: Instance Eq(D) cannot be derived.` gave no place and no reason (the source had said of it since the 1990s: "This message makes no sense to me"). It now points at the field, or its declaration, and says which instance is missing there and, for a type of the same program, what to add:

```
Test.hs:5:19: error: [CANNOT-DERIVE-INSTANCE]
    Eq cannot be derived for D: there is no instance Eq F, which the field x of D needs.
    Add `deriving Eq' to the declaration of F.
  |
5 | data D = D { x :: F }
  |                   ^
```

Test: `errors/cannot-derive`.

The same for others without a place: a missing superclass instance, Enum, Ix and Bounded for types they cannot be derived for, type synonyms and superclasses that go round in circles. Two definitions of a type `T` were reported as two of `#t`. Tests: `errors/no-superclass-instance`, `errors/cannot-derive-enum`, `errors/recursive-synonyms`, `errors/superclass-cycle`.
