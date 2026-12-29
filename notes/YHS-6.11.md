# YHS-6.11 — numbers and tuples shown by ordinary code; small safe expressions computed at once

- **Status:** done
- **Branch:** ticket/YHS-6.11-show (on YHS-1.8)
- **Builder:** Claude
- **Date:** 2026-12-29

Found with the statistical profiler (`YALE_HASKELL_PROFILE=1`) in nofib's programs that were furthest behind GHC.

## Show

- An `Int`, or an `Integer` in a fixnum's range, is shown digit by digit straight onto the list (`shows-fixnum` in `runtime/prims.mumble`). It went through the Lisp printer, which binds its control variables and writes to a stream for each number.
- Tuples of two to seven parts have `Show` instances in `PreludeCore`, as they have for `Eq`, `Ord` and `Ix`. The generic instance looks up each part's dictionary by number.

fish, which shows pictures' coordinates, spent half its time in the two.

## Word to Double

`fromIntegral` of a `Word` past 2^62 to a `Double` made a bignum and scaled it. `word64->double` in `runtime/prims.mumble` is the machine's instruction, twice half the word for one with its top bit set, the last bit kept for the rounding. Portable Common Lisp; SBCL compiles it to a few instructions.

## What is computed early

`backend/box.mumble` marks an argument or a binding that is cheap and cannot fail as computed at once, not put off. A `let` and an `if` never were; now they are when all their parts are, up to a total complexity of 60 (`complexity-limit`): `w' = let w1 = w xor (w shiftL 13); .. in ..`, the next number of a generator. Such an argument of a local loop becomes strict, so that it is passed unboxed. A division stays out unless its divisor is a constant.

## A fault from before

The fuzzer (6200/76) found that with inlining off a test on a constructor with a strict field, folded, took the field's variable out of the `let` that binds it, when the `let` was the value of the variable tested (`constructor-inside-let?` in `backend/optimize.mumble`). The check after each pass reported it as wrong code.

## Looked at and left

- The cost of a thunk (`force-thunk-sequential`) is 15 to 25% of the time in rewrite, cse and ansi. Clearing the stack below it costs nothing that can be measured. The rest is memory traffic.
- A nursery of 4 MB, which fits the cache, would make multiplier's own work a third faster, but a collection copies what lives in the nursery each time, and that costs more than it saves.

## Tests

`lib/show-numbers-tuples`, `language/cheap-early`, `language/strict-field-let`, against GHC.
