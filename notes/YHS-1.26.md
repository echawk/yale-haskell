# YHS-1.26: what every branch needs

- **Wrong code.**  `f n = if n > 0 then f (n - 1) else error "done"` was taken for a function that never
  ends whatever its argument, and a caller could drop its argument's evaluation or report `<<loop>>`.
  A branch that fails needs everything and gives nothing; the analysis took the failing branch's
  "needs everything" for the whole function's.
- **A value that every branch of an `if` or a case needs is computed at once**, and no longer kept as a
  suspension until a branch asks.  A branch that surely fails (`error`) counts as needing all.
  (`branch-marks`, `common-marks`, `fails?`, `compute-clauses-strictness`,
  `backend/strictness.mumble`.)

Measured in one session, best of several: a program that fills 2-D arrays 1.75 s to 1.55 s; the other
benchmarks did not change beyond what repeats differ by.

Test: `language/values-every-branch-needs`.
