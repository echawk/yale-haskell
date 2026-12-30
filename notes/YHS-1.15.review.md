# YHS-1.15 — review

- **Verdict:** approved
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-30
- **Commit reviewed:** the tip of ticket/YHS-1.15-should-compile before this file

## Ran

- Gate from a clean clone, as an ordinary user: ratchet 0 raised (two baselines
  lowered), haskell98 1,199 of 1,199, messages 180, cache 1, haskell-1.2 28 and
  embed 4 pass; liquid fails on `pos/bool03.fq` alone, as before.
- `ghc_should_fail.py --right`, 22 directories: 2,519 of the 2,737 programs GHC
  accepts, 2,349 before.  Programs accepted before and refused now: none.
- GHC's testsuite, whole: 882 of 1,054; four that failed before pass; threadstatus-9333 goes either
  way, as before.  A second run gave 880: throwto002 hung, as it does now and then
  with YHS-1.14 too (15 of 40 runs under a 12 s limit did not finish there, 2 of 20
  here), and unpack_sums_6 asks which of two loops is faster.
- `ghc_should_fail.py typecheck`: 270 of 678 let through, 256 before; the 14 more are kinds that
  are not checked in the new syntax (`forall {k}.` where it is not allowed, a type
  synonym for a polytype), none of them a wrong value.  T5684 and its variants said
  `Internal error`; they say which instance is wanted now.
- Real programs: 45 of 46 runs give what GHC's builds give, as before.
- Compile time of four programs, three rounds: 9.5 and 8.9 s, 9.1 s before.

- After the gate one-parameter classes with a functional dependency (`class A a |
  -> a`) were added: haskell98 (1,200; as root, where `system/directory` fails) and
  messages again, and GHC's programs with functional dependencies.

## Read

- `improve-by-superclasses` unifies only what no binding's type mentions; a first
  version bound a signature's variable (`un :: D a => a -> String`) and gave a
  program that crashed.  `superclass-improvement-kept-general` tests that.
- A match's constraint on the scrutinee's variable is marked in
  `*local-mp-params*`: without the mark the variable lost its class (GHC's
  T15517a).
- `gadt-soft-unify` for a binding without a signature leaves a hidden type that
  has classes, and `coerce`, as they were (JuicyPixels' `lookup`, GHC's T14363a).
- `apply-constr-equalities` is not used in a type with a derived fold: whether a
  field is folded depends on how it is written.
- Yale Haskell accepts some programs GHC refuses for want of a signature
  (`f` matching a GADT without one).  They mean what GHC would give them with it.
