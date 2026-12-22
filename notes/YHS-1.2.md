# YHS-1.2 — Safe prelude image and full safe run

- **Status:** review
- **Branch:** ticket/YHS-1.2-safe-prelude
- **Builder:** Claude
- **Date:** 2026-12-22

## What changed
- `Makefile`, `yale-haskell.asd`, `src/mumble/cl-config.lisp`, `src/cli/startup.lisp`, `tools/build/`: `SAFE=1` builds `build/sbcl-safe/` beside `build/sbcl/`; its executable compiles programs at safety 3 by default.
- `src/compiler/backend/codegen.mumble`, `src/compiler/grin/grin-emit.mumble`, `src/runtime/runtime-utils.mumble`: safe code reports a thunk that is taken apart. A thunk is a cons, so Lisp's own checks take it for a list cell or a pair.
- `src/base/primops-runtime.lisp`: a safe build checks the bounds of byte arrays, which are C memory. `text-runtime.lisp`: its `safety 0` is off there.
- `tests/run-tests`: `YALE_HASKELL_EXE` picks the executable; one more probe.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | `make SAFE=1` builds a safe image | yes | `build/sbcl-safe/haskell98/yale-haskell`, about 19 s |
| 2 | `make SAFE=1 test` runs the whole suite | yes | 933 passed, 1 failed; haskell-1.2 28 passed |
| 3 | Every failure listed | yes | `notes/YHS-1.2/findings.md`: the one failure is from running as root |
| 4 | The default build is unchanged | yes | see the review: emitted Lisp compared before and after |

## How I tested
```sh
make SAFE=1 && make SAFE=1 haskell-1.2
YALE_HASKELL_EXE=build/sbcl-safe/haskell98/yale-haskell tests/run-tests -t 400 -j 4
make && tests/run-tests tests/haskell98/smoke
```
Errors it reports: `unsafeCoerce 5 :: [Int]` gives `The value 5 is not of type LIST`, a thunk taken as a pair gives `A thunk (thunk-unevaluated) where an evaluated value was expected`, and reading word 5 of a 16-byte array gives `bytes 40 to 47 of a byte array of 16 bytes`, where the usual build prints whatever is in memory.

## Environment notes
A fold over 1,000,000 elements takes 0.034 s in the safe build and 0.022 s in the usual one.

## Deviations from the roadmap
Prepared before GATE-0, as the owner asked for progress.

## North-star hooks
The unit cache stays keyed by safety level, so YHS-2.2 can build Agda with the safe executable.

## Known gaps / follow-ups
- `Addr#` accesses are not checked: an address has no known size.
- A field declared with a wrong type is reported where the value is used, not where it was stored.
