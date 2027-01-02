# Review of YHS-1.37

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- An equality that the givens do not give is still refused (checked on a program that GHC refuses too).
- The search over given equalities ends: each type is reached once, and the arguments go three deep.
- An instance's constraint is taken apart only where the signature's reduction does so, by the same function, so the
  two cannot differ.
- No third-party source was copied; the tests are new programs.

Accepted.
