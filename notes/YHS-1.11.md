# YHS-1.11 — the kinds of types

- **Status:** done
- **Branch:** ticket/YHS-1.11-kinds (on YHS-1.10)
- **Builder:** Claude
- **Date:** 2026-12-30

The parser skips kind signatures and nothing looked at kinds afterwards, so
`f :: Maybe Maybe` and `g :: Monad Int => Int` compiled, and `instance Functor
Int` gave eight errors that named no place.  It is the gap that
`doc/STRATEGY-CODE.md` 4 left open, and the largest class of GHC's
`should_fail` programs that we accepted.

`src/compiler/tdecl/kinds.mumble`:

1. After the type declarations have become definitions, those that refer to
   each other are found (Tarjan's algorithm) and the kinds of their parameters
   inferred together, as Haskell 98 4.6 says.  The result is kept in the
   definition (`tycon-def-kind`, `class-kinds`) and in the unit cache.
2. Instances' heads and contexts are checked next, before any code is made for
   them.
3. A signature (`f :: t`, `e :: t`, `(p :: t)`, a foreign import) is checked when
   the scope phase has resolved it.

It is on the side of letting through.  A parameter that nothing constrains has
kind `?`, which agrees with every other: a polymorphic kind for GHC, `*` for
Haskell 98, so `data P a = P` still takes a `Maybe`.  So have type families,
promoted constructors, constraints, and types of no Haskell module.  A module
that writes a kind variable (`T :: k -> Type`) may use a type at two kinds within
the declarations that define it; a mismatch there makes the kinds unknown
and is no error.  What the program's kind signatures say is not used, which is
most of what is still accepted wrongly.

`YALE_HASKELL_KINDS=0` turns the check off.

## What it refused at first

- GHC's PolyKinds10: `'(a, [], c)`, whose tick the parser drops.  Tuples have an
  unknown kind under DataKinds.
- Two of ours by mistake: a class applied to types is a literal type
  inside (`Dict (Show Int)`), and dictionaries' own types.
- One of ours rightly: `language/fundep-instance-context-only-variable.hs` used
  `s` as a type and as a constructor.  GHC refuses it too; corrected.

## Beside it

The new test's `Named (f a)` beside `Named Maybe` did not work: the instance for a
type constructor was taken whatever the number of its arguments.  The instances
are looked up by that number too now (`lookup-instance/type-1`).

## Measured

| | before | after |
|---|---|---|
| wrong programs accepted, of GHC's 679 in typecheck/should_fail | 270 of 678 | 265 |
| GHC's testsuite | 875 | 874, and PolyKinds10 mended after it |
| compiling alex, type declarations and scope phases | 0.227 s | 0.234 s |

The Bluespec compiler compiles, and the 45 runs of real programs give what
they gave.  Only six more programs of `should_fail` are refused: most of its kind errors
are in kind signatures.  Tests: `language/kinds-accepted.hs` (against GHC's
output), `tests/messages/cases/kinds.txt`.
