# Review of YHS-1.34

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- `improve-by-instance-head` acts only where no other instance could be meant and nothing is given for the class.
- The change of `fail` in do blocks is seen by programs that relied on the Prelude's failure; GHC never had it.

Accepted.
