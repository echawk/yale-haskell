# Review of YHS-1.33

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- The new check refused three right programs of GHC's (T12957a, T22788, T20922) at first; all three are accepted.
- One program that GHC refuses (T8044) no longer gets through.
- Of two equalities given for one type in nested matches the inner is taken; GHC took the outer in one case tried.

Accepted.
