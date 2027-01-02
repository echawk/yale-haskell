# YHS-1.46: ECL and CI after YHS-1.44

- ECL did not build: its `runtime.lisp` loaded Bordeaux Threads after `ffi-runtime.lisp`, whose blocks of memory
  (YHS-1.43) have a lock.  It and trivial-garbage are loaded first now.
- A shell warning that only CI's version of the linter gives, in `tests/run-tests`; and `tools/build/warm` says what it
  does when it can't save an image with an `if`.
