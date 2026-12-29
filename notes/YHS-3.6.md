# YHS-3.6 — Compile-time benchmark

- **Status:** done
- **Branch:** ticket/YHS-3.6-compile-time (on YHS-6.5)
- **Builder:** Claude
- **Date:** 2026-12-29

Done before GATE-2, at the owner's request to find what is slow.

## What changed
- `bench/compile-time`: see its header.
- `csys/interface-data.mumble` (new), called from `csys/compiler-driver.mumble` and by the interface files themselves: interfaces are stored as data and interpreted at load. An interface with a form the interpreter doesn't know is compiled as before; `YALE_HASKELL_TRACE=1` says so. No library module needs that.
- `make warm` (`tools/build/warm`): the common library modules into the cache.
- `YALE_HASKELL_PROFILE=compile`: the profiler on the compiler.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Times a fixed set with a cold cache | partly | library imports in seven sets. vector, lens and aeson are not here (no access to Hackage), and tests/haskell98/lib is mostly these library modules |
| 2 | A dated table | yes | bench/RESULTS.md, 2026-12-29, before and after |
| 3 | The slowest five modules | yes | same; phases per set, not per module |

## Decisions
- Macros are expanded when the file is written, so loading does no expansion and needs no macro.
- `eval` was not an option: SBCL's compiles, ECL's is a bytecode compiler.

## Known gaps / follow-ups
- vector, lens and aeson, on a machine that has them.
- Data.Sequence's 3.7 s: its size (much of it inlined copies) in SBCL.
