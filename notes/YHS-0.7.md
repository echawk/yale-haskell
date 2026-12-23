# YHS-0.7 — ECL and ABCL baselines (the ECL part)

- **Status:** partial: ECL done, ABCL not run
- **Branch:** ticket/YHS-0.7-ecl-baseline
- **Builder:** Claude
- **Date:** 2026-12-23

## What changed
- `src/base/host-runtime.lisp` (new): raw memory, compare-and-swap, barriers, finalizers and mutexes under SBCL's names, in package YALE-HOST: SBCL's own symbols there, CFFI, Bordeaux Threads and trivial-garbage elsewhere. `parallel-runtime.lisp`, `primops-runtime.lisp` and `concurrent-runtime.lisp` use it, and `tools/build/runtime.lisp` loads them on every Lisp.
- `src/base/host-posix.lisp` (new): sb-posix's functions over CFFI. `posix-runtime.lisp` and `system-prims.mumble` (macros `posix` and `if-posix`, `io-errors.mumble`) call them.
- `cl-definitions.lisp`: `wrapping-op` and `wrap-fixnum` (Int arithmetic wraps on every Lisp), `call-compiling-data` (no C optimization for a unit's interface), a stack check at (safety 0) on ECL.
- `concurrent-runtime.lisp`: on ECL an interruption waits while a lock is held, a waiting thread polls, and Haskell threads are ECL's own threads instead of Bordeaux Threads'. An interruption that reaches a thread as it ends no longer looks at the main thread's exceptions (every Lisp).
- `lib/threads.hs` killed a thread that might not have started; it now waits for it. GHC 9.4.7 prints the same, apart from the number in a `ThreadId`.
- `compiler-driver.mumble`: on ECL a program's own modules are compiled, not evaluated as bytecodes.
- `ffi-runtime.lisp`: memory a Haskell program allocates and frees is always C's `malloc` and `free`; callbacks work on ECL.
- `tools/build`: the libraries' compiled files are the build's own; `start.lisp` says why it cannot start; the launcher sets the C stack with any `sh`; yale-liquid is loaded when `--liquid` first needs it.
- `tests/run-tests`, `Makefile`: `make LISP=ecl test` and `YALE_HASKELL_LISP=ecl tests/run-tests` test ECL's build. `system/system.hs` runs the executable under test.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | `make LISP=ecl` and its test run on the current suite | yes | below |
| 1 | the same for ABCL | no | not installed; needs a machine that has it |
| 2 | Counts with date and version in PORTABILITY.md and baselines.md | yes | both |
| 3 | New failures listed | yes | PORTABILITY.md, with their causes |

## How I tested
```sh
make LISP=ecl
make LISP=ecl test TESTFLAGS="-j 4 -t 300"    # with the library already in the unit cache
```
ECL 21.2.1, haskell98: 995 passed, 3 failed (`language/show-integral`, `lib/intmap-negative`, `prelude/length-long`), 1 skipped (standalone executables). The 37 thread, STM and exception tests passed three times in a row. haskell-1.2 and embed were not run on ECL.

## Deviations from the roadmap
The ticket asks for the failures to be listed, not fixed. 56 of 998 tests failed at first; those with a simple cause were fixed, as the user's rule is portable Common Lisp with fast paths for each implementation.

## Known gaps / follow-ups
- ECL 21.2.1 was tested, on Linux. `host-posix.lisp`'s macOS numbers are from its headers' published values and have not been run; ECL 26 on macOS should be checked.
- What still depends on SBCL is listed in PORTABILITY.md.
