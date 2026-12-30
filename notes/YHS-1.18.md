# YHS-1.18: signatures with gaps

`f :: _ -> Int -> a -> a` was dropped and the type inferred, so that what the signature did say
was not checked, and a gap without PartialTypeSignatures was not an error.

`type/partial-signatures.mumble` ties the definition's type to the signature before the body is
typed: each `_` is a type variable of its own, a name has to stay a variable, and the names of an
explicit `forall`, and named gaps (NamedWildCards), scope over the body.  After the body
the classes are compared: one that a named variable needs is written, or `_ =>` lets it be.
As in GHC:

- a class that is written is part of the type, needed or not;
- a gap that needs a class without `_ =>` is one type for all uses, or a default;
- a context in the signature lifts the monomorphism restriction.

Without the extension the gap is an error that says what belongs there:

    f.hs:1:1: error: [SIGNATURE-GAP]
        The signature of `g' has a gap (PartialTypeSignatures would allow that).
          _ is w
        In full:
          g :: Show w => w -> String

`e :: _` is a `let` with such a signature.  Where GHC allows no gap it is an error here: a
class's or an instance's method, a data declaration, a type synonym, the right-hand side of a
family's equation, a default signature, and `_` before another constraint.

Left: GHC's warning that names each gap (`-Wpartial-type-signatures`); a constraint without
type variables, or one on a variable that is not in the type, in a signature with `_ =>`
(T21719, T13482); `_` in a nested context; gaps in pattern signatures are not reported.

Tests: `language/partial-signatures`, `partial-signature-classes`, `partial-signature-contexts`;
`tests/messages/cases/signatures.txt`.
