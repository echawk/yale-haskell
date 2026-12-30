# YHS-1.16: an exception from another thread leaves nothing broken

GHC's `throwto002`, two threads that kill each other all the time, hung now and
then (15 of 40 runs with YHS-1.14 did not finish in 12 s).

**The hang.**  An exception another thread throws arrives between any two
instructions.  Between a thunk's claim (the compare-and-swap) and its entry on the
trail, and between its leaving the trail and its value, it left the thunk
blackholed for good, and every thread that wanted it waiting.  Those moments are
marked now (`*settling*`, `src/runtime/runtime-utils.mumble`); an interruption that
finds one notes that it came, and the exception is raised when the moment is over.
`restore-blackholes` is such a moment as a whole.  Plain Common Lisp: two special
variables the thread itself sets, no `without-interrupts`.

**A handler passed over.**  Looking for the first one's cause showed another fault.
While the host looks for the handler of a thread's own exception, and unwinds to
it, a second exception from another thread went to the handler further out.  GHC
does not: raising masks the thread in one step.  `throw-exception`
(`src/compiler/top/errors.mumble`) masks it before the host signals, and
`handler-case-masked` (`src/runtime/io-errors.mumble`) does for what the host
signals itself (a division by zero), as soon as the handler is found.

With that `mask` and its `restore` need no handler of their own to put the state
back (`withMaskState`, `lib/haskell98/ConcurrentBase.hs`): the handler that takes an
exception goes back to its own state.  A program that is mostly `modifyMVar_`
takes 1.27 s, 2.09 s before (`bench/RESULTS.md`).  `with-blackhole-restore` (the interactive
system, `embed`) puts the state back after an exception nobody took.

A spark has a thread record of its own (`run-spark`), so that its handlers do not
change the main thread's masking.

Left: a division by zero that the host signals itself has the moment between the
signal and its handler.  `threadstatus-9333` depends on when threads run.

Test: `lib/throwto-each-other` (GHC gives the same; hung in 2 of 6 runs before).
