# Review of YHS-1.24

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- The order of dictionaries is the delicate part: the check between passes (`YALE_HASKELL_LINT=1`)
  does not see it, and the tests compare output with GHC instead.
- The one-parameter case is still refused; it is in the note.

Accepted.
