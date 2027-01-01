# Review of YHS-1.39

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- `UArray` is a newtype of `Array`, so the vectors and the primitives are those there were; its role is nominal, as its
  elements' representation depends on their type.
- Sharing in `unsafeFreeze`/`unsafeThaw` is refused between an array with evaluated elements and one without: a bit
  vector cannot hold a thunk.
- The enumeration test in float-out looks for a self-recursive producer whose step is cheap; other lists are still
  shared.
- The strict `accumArray` departs from the Report, as base does.

Accepted.
