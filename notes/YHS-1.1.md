# YHS-1.1 — Safe mode for program and library units

- **Status:** review
- **Branch:** ticket/YHS-1.1-safe-mode
- **Builder:** Claude Opus 5.6
- **Date:** 2026-12-22

## What changed
- `src/compiler/csys/compiler-driver.mumble`: `$YALE_HASKELL_SAFETY` (0, 1 or 3) picks the code quality of generated code.
- `src/compiler/command-interface/command-utils.mumble`: the level is part of the unit cache's directory name.
- `src/cli/cli.lisp`: another value is refused before anything is compiled.
- `tests/run-tests`: four probes. README, CHANGELOG, tests/README and the `correctness` skill say how to use it.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | Levels 1 and 3 | yes | probes `YALE_HASKELL_SAFETY=1 reports a type error`, `=3 ...` |
| 2 | Cache keyed by level | yes | probe `keeps a unit cache per level`: three `Lie.fasl` files, and the unchecked one is untouched |
| 3 | Default unchanged | yes | `compile --emit lisp` of a Data.Map program is the same as on ng, apart from the numbers in generated names |
| 4 | A type error is reported, not a crash | yes | `unsafeCoerce 42 :: [Int]`: `The value 42 is not of type LIST` |

## How I tested
```sh
YALE_HASKELL_SAFETY=3 tests/run-tests tests/haskell98/smoke    # 13 passed, 0 failed
```

## Environment notes
SBCL 2.6.10, Linux x86-64.

## Deviations from the roadmap
Prepared before GATE-0, as the owner asked for progress.

## North-star hooks
The unit cache is keyed by safety level.

## Known gaps / follow-ups
- The Prelude in the image and the runtime stay unchecked, and a thunk where a value is expected is not noticed: YHS-1.2.
