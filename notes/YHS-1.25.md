# YHS-1.25: run-time errors, small integers, readers and the edges of the library

About 1,500 calls of the Prelude, the numeric types, arrays, lists, files, exceptions, `read`, `printf`
and the containers were run with GHC 9.4.7 and Yale Haskell.  What differed:

- **Arrays indexed by a derived type read past their ends.**  A derived `Ix` did not check its
  bounds; it does now, with GHC's messages.  `Ix` has `unsafeIndex` as in base (GHC.Ix exports it).
- **Small integer types** (`Int8` .. `Word64`, `Natural`): `quotRem` and `divMod` by zero fail when the
  result is asked for and not when a part of it is, as GHC's; `toEnum`, `succ`, `pred` and
  `fromEnum` at their limits give GHC's messages (GHC.Enum).  `Data/Int.hs` and `Data/Word.hs` are
  generated: edit `tools/gen/gen-intword.py`.
- **Derived `Enum`** has `succ`, `pred` and `toEnum` with GHC's messages, which name the type and the
  place of the deriving clause.
- **`x % 0`** throws `RatioZeroDenominator`, an ArithException, where it was an ErrorCall.
- **`read` and `lex`** read GHC's lexemes (`scanNumber`, `spanExponent`, `lexNumber`, in
  PreludeNumeric and PreludeText): `0x1F`, `1e3` as an Int, string gaps, character codes, and
  nothing after a bad exponent.  Of 996 readings all are as GHC's.  Reading a Double is about five
  times faster (688 ms to 102–149 ms for the same text).
- **Messages** of `chr`, `digitToInt`, `intToDigit`, `showIntAtBase`, `^`, `cycle`, the partial folds of
  Foldable, ByteString's and Text's partial functions, `getEnv`, `exitWith (ExitFailure 0)`.
- **Places**: a failed match of a function names the function's equations from the first to the
  last, as GHC does, and the clauses of an operator are said to be the function's without
  quotes.  An uncaught exception in a thread is printed with the program's name.
- **`import Prelude hiding (..)`** brought in names of `Ix` that the Prelude does not export.
- `scanl1`, `scanr1` of `[]`; `genericTake`, `genericDrop`, `genericSplitAt` of negative numbers;
  `annotateIOError`.

Not the same: an `Int` has 62 bits here (a fixnum), and base's file locking ("resource busy") is
not imitated.

Tests: `language/small-integer-division`, `lib/read-lexemes`, `lib/list-edges`, `lib/number-edges`,
`runtime-errors/library-messages`, `runtime-errors/places`.
