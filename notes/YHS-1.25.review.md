# Review of YHS-1.25

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- Every expected output is GHC 9.4.7's.
- The unchecked array index is the one that mattered: it read memory past the array.
- `Data/Int.hs` and `Data/Word.hs` are the generator's output, checked by running it again.

Accepted.
