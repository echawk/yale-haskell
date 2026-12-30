# YHS-1.13 — review

- **Verdict:** @VERDICT@
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-30
- **Commit reviewed:** the tip of ticket/YHS-1.13-family-overlap before this file's last change

## Ran

- Gate from a clean clone, as an ordinary user: @GATE@
- GHC's testsuite: 874 of 1,054.  The one that does not pass, conc016, says of itself that it
  is not deterministic (two threads throwing at each other); run by itself it
  passes 68 times of 70, and the change touches nothing at run time.
- `ghc_should_fail.py typecheck`: @SHOULD@

## Read

- `equations-disagree?` unifies fresh instances, so nothing of the program is
  bound; `heads-could-agree?` keeps a family of many instances from being compared
  pair by pair.
- A right side that is a family's application is reduced before it is compared, which GHC
  does not do: a pair that GHC refuses can pass.
