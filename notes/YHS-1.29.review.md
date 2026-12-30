# Review of YHS-1.29

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- The strictness of a parameter is read from one place, so a caller and the function agree by
  construction; the flag is kept in interfaces and in copies of functions.
- The one-method classes whose method is a function are left as they were, on purpose: they are the common
  ones, and the cost of a check at each use was not measured.

Accepted.
