# Review of YHS-1.30

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- An inner binding only leaves a class for later when a signature around it gives that very class (or a
  subclass) at that very type, so a missing instance is still an error; three wrong programs were tried.
- The choice between two equal constraints in scope differs from GHC in one case; noted, not mended.

Accepted.
