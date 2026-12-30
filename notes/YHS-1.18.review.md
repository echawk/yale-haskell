# YHS-1.18: review

Reviewer: Claude (the session that also wrote the ticket, so not an independent
reader).

- GHC's `partial-sigs/should_fail`: 10 of the 66 programs that GHC 9.4.7 refuses are let through
  (20 when the ticket's first part was done, with two crashes and three that timed out); no
  crash and no time-out.
- The rest of the measurements are in `notes/YHS-1.17.review.md`: both were measured together.
- `tests/messages`: 20 new cases of wrong signatures and type families.

Read: the names in a signature are compared after the body is typed and before it is generalized,
so a name that another definition of the same group fixes is seen.  A class at a gap makes its
type variable non-generic only with the extension on; without it the error is the last word on
the type.
