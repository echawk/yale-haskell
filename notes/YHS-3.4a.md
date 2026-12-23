# YHS-3.4a — Wrong results (with YHS-3.4b, the runtime)

- **Status:** review
- **Branch:** ticket/YHS-3.4a-wrong-results, ticket/YHS-3.4b-runtime
- **Builder:** Claude
- **Date:** 2026-12-23

## What changed
3.4a, the compiler:
- `backend/optimize.mumble`: matching a constructor application evaluates its strict fields: the folded test is `seq x True`, and a selection is folded only where the other strict fields are known to be evaluated (`*forced-vars*`).  `(sel0 p, sel1 p)` becomes `p` only where p is evaluated.
- `backend/codegen.mumble`: in a recursive let, a value built at once that uses a strict one stays after it.
- `type/dictionary.mumble`, `mp-classes.mumble`: an instance whose context leads back to itself gets a recursive dictionary (`*dicts-in-progress*`).
- `type/expression-typechecking.mumble`, `tdecl/instance.mumble`: the methods in a multi-parameter instance's dictionary take their own dictionaries in the class's order, all of them.

3.4b, the runtime:
- `src/base/concurrent-runtime.lisp`: `throwTo` waits until the exception is raised; an exception is no longer lost while a thread is being made, or replaced by a second one; `threadStatus`, `listThreads`, bound threads, `threadCapability`.
- `src/base/base-runtime.lisp`: handlers run masked.
- `Control/Exception.hs`: the runtime's errors are PatternMatchFail, RecSelError, RecConError, NoMethodError and NonTermination; ArrayException, AllocationLimitExceeded.
- `src/runtime/handle-prims.mumble`: `hPutStr` evaluates the string outside the handle's error wrapper, in pieces as GHC does.  Haskell 1.2 style `appendChan` still writes each character as it comes.
- Floats: huge literals are infinite; decodeFloat, min, max, signum, scaleFloat of NaN and infinities.
- C's stdout is flushed at exit.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | PASS count rises | yes | 657 to 700 |
| 2 | No other count falls | yes | no test newly fails |
| 3 | Regression tests | yes | `language/strict-fields-match`, `lazy-pair-rebuild`, `method-context-class-variable`, `self-referring-instances`; `lib/throwto-masking`, `runtime-error-exceptions`, `hputstr-exceptions`, `float-specials` |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98
tools/conformance/metamorphic.py -j 3 tests/haskell98/language tests/haskell98/syntax
tools/fuzz/run --seed D1 --count 300 -j 3
```
Expected outputs are GHC 9.4.7's.  Run times of bench's interp, queens, tree, wheel, nfib and bigint are within 3% of the build before.

## Deviations from the roadmap
None.

## Known gaps / follow-ups
- A program that caught a failed match as an ErrorCall must now name PatternMatchFail, as with GHC.
- YHS-3.4c, 3.4d, 3.7 and 3.8.
- A deadlocked thread is found only when no other thread can run.
