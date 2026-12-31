# Review of YHS-1.32

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- The refused Traversable was a fault of YHS-1.28 that went out on ng for an hour; the test added is the common
  form of it.
- Which operator of `a + b <= c` is the constraint's own is told by its name, as fixities are not known when it is
  parsed: another class operator beside arithmetic still takes the first.

Accepted.
