# Review of YHS-1.42

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- The locks and stamps of the unit cache (unit-cache.mumble) already allowed for several processes that write it;
  nothing there changed.
- A process that dies leaves its unit taken: the first one sees its exit status, stops the rest and compiles alone.
- Smoke and modules' tests with `YALE_HASKELL_JOBS=4` and an empty cache: 98 passed.  Koka built by four processes
  compiles the samples tried as before.
- Killed by TERM, INT and KILL in the middle: no process is left and no directory.
- The warnings of units that other processes compiled are shown, in the plan's order.

Accepted.
