# YHS-0.9a — Large derived records compile in seconds

- **Status:** review
- **Branch:** ticket/YHS-0.9a-large-record-compile-time
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `src/compiler/derived/text-binary.mumble`: a constructor of more than 16 fields is read by top-level functions of 16 fields each (`read-constructor`); a record of more than 32 passes its `show-fields` functions the record, not every field.
- `tests/haskell98/language/derived-read-groups`, `derived-show-groups`: new.
- `doc/plans/ROADMAP.md`: numbers, under "Compile-time audit".

## Cause
`derived-read-large-record.hs` (270 fields), which timed out at 120 s in YHS-0.9, takes 50 s of CPU on an idle machine, nearly all in SBCL (`sb-sprof`: register allocation and `ir1-optimize` of one function). The build change of YHS-0.9 has nothing to do with it; a busy machine doubled the 50 s.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | The test is far from its limit | yes | `compile 50.402 s cpu` before, `compile 9.069 s cpu` after |
| 2 | Same parses in the same order, same output | yes | new tests' `.stdout` from GHC 9.4.7; identical by default, `-O`, `--backend flic`, `-g none` |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98/language/deriv*.hs tests/haskell98/*/*{read,show,record}*.hs   # 0 failed
make haskell-1.2 && tests/run-tests tests/haskell-1.2   # 20 passed, 0 failed
```

## Environment notes
GHC 9.4.7 (Ubuntu), not 9.14.1: Haskell 98 deriving only.

## Deviations from the roadmap
A new ticket, not in the roadmap: a reviewer adds it.

## North-star hooks
None affected.

## Known gaps / follow-ups
- Eq and Ord of 270 fields: 4 s and 17 s.
