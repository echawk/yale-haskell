# Review of YHS-1.43

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- A piece of memory holds on to the state of its block, and a `ForeignPtr`'s finalizers hold on to the piece's cell, so
  a block is freed after the finalizers of its pieces have run.  `foreignptr-memory` and `byte-array-pinned` fill and
  check 2,000 and 20,000 pieces.
- A small array whose address is taken all the same keeps its whole block for good (`keep-bytes`), 64 KB where it was
  the array.  GHC gives no such address.
- The lock of the blocks is taken for every piece, also by one thread; it does not show in the profile.
- The port of binary leaves out the instances of Type.Reflection's types.
- New tests, expected output from GHC 9.4.7: `binary-incremental`, `binary-instances`, `bytestring-builder-steps`,
  `hgetbuf-raw-bytes`, `foreignptr-memory`, `byte-array-pinned`, `interleave-undefined`, `undefined-actions`.
  `binary.stdout` was wrong in one line (a message that the old port had made up) and is GHC's now.

Accepted.
