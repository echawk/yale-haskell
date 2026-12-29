# YHS-3.22 — A stack overflow is an exception, and the stack has its guard pages

- **Status:** done
- **Branch:** ticket/YHS-3.22-stack-overflow (on YHS-3.21)
- **Builder:** Claude
- **Date:** 2026-12-29

GHC's conc012 catches a stack overflow in a forked thread; here the thread died with SBCL's "CORRUPTION WARNING .. Memory fault" and the program was blocked for ever.

- **The guard pages.** `run-with-program-stack` (`src/cli/cli.lisp`) wrote the program's stack size as 64 bits into SBCL's `thread_control_stack_size`, which has 32. That cleared the variable beside it (0x7FFF, the page size's mask), and no thread made after it had a guard page: an overflow ran off the end of the stack, into whatever is mapped there. Shown outside Yale Haskell with a script of 10 lines: with the 64-bit write, a memory fault at the stack's start; with 32 bits, `control-stack-exhausted`, twice in a row.
- **The exception.** `prim.catch-any` catches the host's condition (SBCL, ECL) as the runtime's "stack overflow", which `Control.Exception` gives as `StackOverflow`, a `SomeException`, a `SomeAsyncException` and no `ErrorCall`.
- **`SomeAsyncException`.** `ThreadKilled` and the other `AsyncException`s were not `SomeAsyncException`s, so a handler that lets those pass (as async's and safe-exceptions' do) swallowed `killThread`.

SBCL still prints its own lines on standard error ("Control stack guard page unprotected"). Test: `lib/stack-overflow-exception`.
