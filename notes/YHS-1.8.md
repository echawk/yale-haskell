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

Signatures: a definition less general than its signature gave "Signature too general: (Maybe t1) for the signature's variables of f."; it says now that `a` would have to be `Maybe t1`, or that `a` and `b` would have to be the same type. A signature is shown with the variables' names it was written with, not `a`, `b`, `c`; a method by its name, not `i-Coll-List-ins`; and a constraint missing beside another one (`Ord elt` where `Eq elt` is given) with the signature that would do, as where none is given. Test: `errors/signature-names`.
