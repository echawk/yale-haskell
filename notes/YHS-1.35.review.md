# Review of YHS-1.35

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- An instance that binds the wanted types now waits where another could be meant; three programs of ours broke on
  the way (a head's variable of another kind, data families) and pass again.
- The loop over the state token is told by the function's type: one without a type known still gets `<<loop>>`.

Accepted.
