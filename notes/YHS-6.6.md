# YHS-6.6 — A module's own functions that are used once, or not at all

- **Status:** done
- **Branch:** ticket/YHS-6.6-inline-once (on YHS-3.17)
- **Builder:** Claude
- **Date:** 2026-12-29

nofib's fulsom was the program furthest behind GHC, 37 times its time: `main` repeats `picture n` 1,000 times, most of which does not depend on `n`. GHC finds that because it inlines `picture` and `go`, which are used once, and floats the rest out. Here they stayed functions, so full laziness (YHS-6.5) saw nothing to float.

## What changed
- `backend/usage.mumble` (new, optimizer `once`): see its header. After some passes of the optimizer it walks a module's code from what must stay, drops the functions that nothing uses, and has the next pass inline those with one saturated call (up to 200 nodes).
- `--main-is NAME` keeps NAME, and is part of the unit cache's key, since what a unit holds now depends on it.

## Decisions
- Only names that a program can give: the compiler's own (dictionaries, methods, specializations) may be referred to from tables and interfaces.
- Not in the library: the compiler puts some of its unexported names in programs (`pushCallSite`).
- Not with Template Haskell in the module, foreign exports, or in the interactive system: unexported names can be asked for there.
- Not into an exported function that is small enough to be inlined in other modules: `octcsg n = pruneoct n . makeoct` would no longer be, and fulsom's gain was gone. For the same reason not before the fourth pass, when such functions have their small form.
- `module Main where` exports everything, as in GHC, so nothing is dropped there.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | A measured gain, nothing much slower | yes | bench/RESULTS.md, same day |
| 2 | The same results with the pass on and off | yes | metamorphic and fuzz runs, in the review; `language/used-once` |
