# YHS-1.14 — review

- **Verdict:** approved
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-30
- **Commit reviewed:** the tip of ticket/YHS-1.14-inference-leftovers before this file's last change

## Ran

- Gate from a clean clone, as an ordinary user: ratchet 0 raised,
  haskell98 1,171 of 1,171, messages 181, cache 1, haskell-1.2 28 and embed 4 pass;
  liquid fails on `pos/bool03.fq` alone, as before.
- GHC's testsuite, whole, before the last commit: 874 of 1,054, five that failed
  before pass, four that passed do not.  Three of those four were this ticket's
  and are fixed and pass by themselves (hasfieldrun03, TH_repPrimOutput and
  TH_repPrimOutput2); threadstatus-9333 passes one time of three with the
  commit before this ticket too.  That makes 877 without counting it.
- `ghc_should_fail.py typecheck`: the same programs let through as before
  (256; run next to other work, two programs timed out in one of the two
  compilers and are refused by themselves).
- Real programs: 45 of 46 runs give what GHC's builds give, as before.  The
  Bluespec compiler compiles, and the first 151 commands of bsc.bugs give what
  they gave before (the run was cut off by its time limit there).
- Compile time of four of those programs, three rounds: 9.6 s, 9.5 s before.
- 19 small programs in the styles of known libraries against GHC.

## Read

- `gadt-equal-types?` was there for unification; the searches for a given
  constraint use it only after the plain comparison has failed.
- A type variable's kind is known only from the classes KnownSymbol, KnownNat and
  KnownChar and from a signature that is a single name.  Two instances GHC tells
  apart by another kind (Bool, a list) are still taken for overlapping; they are
  refused, not confused.
- `type-from-instance-equality` acts only where a type would otherwise be
  ambiguous, and only for a class with one instance.
- PreludeModern is loaded for a program that names one of six extensions without
  the modern Prelude; its names are not in scope there.
