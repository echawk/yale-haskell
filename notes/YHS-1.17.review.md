# YHS-1.17: review

Reviewer: Claude (the session that also wrote the ticket, so not an independent
reader).

Measured with YHS-1.18 on top, which is the state that was merged:

- `ghc_should_fail.py typecheck`: 259 of the 678 programs that GHC 9.4.7 refuses are let
  through (270 with YHS-1.15), one crash (9), one that times out.
- `ghc_should_fail.py --right`, 22 directories: 2,531 of 2,737 accepted (2,519 with YHS-1.15);
  none that YHS-1.15 accepted is refused.
- GHC's test suite: 884 of 1,054 pass (882 before); `unpack_sums_6`, which measures time, is
  the only one that passed before and does not now.
- 45 of the 46 real programs tried (Alex, Happy, Haddock, Lua, C and others) give GHC's output;
  the other, `qcompute_size` of language-c, differed before.
- haskell98: 1,209 of 1,210 as root, where `system/directory` fails as always.

Read: `finish-family-equalities` reports only what stands at a top-level signature's own
variables, and says nothing in a binding that has local constraints, where a match may decide
more than the compiler sees.  That keeps wrong programs in (those let through are mostly these
and kind errors), but no right one out that was tried.

Found while the next ticket was written, and fixed there: `C m ~ (,)`, given, did not decide
`C m a b`, so three right definitions were refused.
