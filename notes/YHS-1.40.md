# YHS-1.40: husk, c2hs and the Koka compiler

Three more open-source programs, built with GHC 9.4.7 here and run with both.  Packages that GHC does not come with have
small stand-ins (not in the repository).

- **husk** (justinethier/husk-scheme, 11,000 lines), a Scheme interpreter: its test suite's output is the same, 895 tests
  passed and 1 failed in both, at the first try; so are its examples.
- **c2hs** (haskell/c2hs, 13,000 lines, with language-c): its 86 `.chs` files, the same `.hs`, `.chs.h`, `.chi` and
  messages.
- **koka** (koka-lang/koka, 59,000 lines), built by both: its test and sample programs, 694 files, compiled to
  JavaScript with types and core shown.  The output is the same for 683, and for the other 11 but for how a syntax
  error is worded (below); `caesar.kk` and the library give the same 65 files, 30,000 lines.

What they showed:

- **A Text or ByteString taken apart from the front copied all the rest at each step** (`T.uncons`, `B.tail`): Koka's
  lexer over its saved interfaces took 16 of 17.6 seconds.  A slice of 64 characters or more is now a PIECE
  (`text-runtime.lisp`), which shares the text it is of; primitives work on its part of the string, or make a copy of it
  once.  17.6 s to 1.9 s (GHC -O0: 1.1 s).  `copy` gives a text of its own, as in the text package.
- `show` and `displayException` of a caught `error` give its call stack, as base 4.17; `ErrorCallWithLocation` holds it.
  (Not the same text for `head []`, where GHC's has three lines of its own library.)
- A failed `assert` throws `AssertionFailed`, with its call stack; it threw an `ErrorCall`.  `GHC.Base`'s is the same
  function.
- `newtype T a = T (M a) deriving (MonadReader R)` for `type M a = ReaderT R (State S) a`: refused, as the parser takes
  the last argument off the field's type and a synonym is then given too few.

Koka's messages for a syntax error differ in eleven programs: the library here is parsec 3.1.18, GHC 9.4.7's 3.1.16, and the
two choose between errors at two places differently.

Tests (output from GHC 9.4.7): `lib/text-pieces`, `error-call-stacks`, `assert-throws`;
`language/derive-through-synonym`.  `lib/arith-exception` prints the first line of its error.
