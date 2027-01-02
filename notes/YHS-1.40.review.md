# Review of YHS-1.40

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- A piece is seen by the primitives of `text-runtime.lisp` only: every other use of a Text goes through them.  Each
  that wants a string takes `whole`; `lib/text-pieces` runs 42 operations on ten pieces and compares with copies.
- A piece keeps its text alive, as in GHC; short ones are copied, so that a word taken from a file does not.
- Its copy is stored in one slot, written once with equal values, so threads may race for it.
- The location of an error was in the runtime's condition before; only Control.Exception did not pass it on.

Accepted.
