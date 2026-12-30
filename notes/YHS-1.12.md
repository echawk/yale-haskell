# YHS-1.12 — what coerce may not do

- **Status:** done
- **Branch:** ticket/YHS-1.11-kinds (on YHS-1.11)
- **Builder:** Claude
- **Date:** 2026-12-30

`Data.Coerce.coerce` had the type `a -> b` and no check: `coerce (3 :: Int) ::
Bool` compiled and printed `True`, and `newtype Age = Age Int deriving Show via
Bool` showed an `Age` as a `Bool`.

`src/compiler/type/coercions.mumble` keeps the types of each `coerce` and refuses
those that surely are represented differently, when a signature has been
checked (its type variables are told apart there) and at the end of the module.
Two types are surely different when, with every newtype taken off, their type
constructors differ, or a parameter differs that a constructor of the type holds;
or a signature's type variable meets another, or a type.  `deriving .. via` compares
the two types the same way.

What isn't sure is let through: a type family, a type variable still open, a
newtype not applied to all it takes, a phantom parameter, one whose role an
annotation makes nominal (`coerce` from `Map Int a` to `Map (Down Int) a`), and
anything under a `Coercible`, equality or other multi-parameter constraint, a class
with such a superclass, or a match of a GADT, any of which may say that the two
are the same.  So it is no `Coercible` solver, and GHC refuses more.

## Beside it

`r <- newIORef (Age 1); readIORef (coerce r :: IORef Int)` was an error: the
annotation unified `r`'s type with `IORef Int` before the binding had said what it
is.  A coerce at the type of a variable from around it waits for the
enclosing declaration now (`coercion-waits?`).

## Tests

`language/coerce-accepted.hs`, 24 lines of right uses against GHC's output;
`tests/messages/cases/coercions.txt`.
