# YHS-3.7 — Run-time errors with their places (with YHS-3.9, compile errors)

- **Status:** done
- **Branch:** ticket/YHS-3.9-compile-errors
- **Builder:** Claude
- **Date:** 2026-12-23

The owner asked for good diagnostics: errors that point to the source line and say clearly what went wrong, when compiling and when running.

## What changed
3.9, compile errors:
- `ast/modules.mumble`, `parser/`: a node's place has a column and an end, not only a line.
- `top/errors.mumble`: one format, `FILE:LINE:COLUMN: error: [ID]`, the message, the source line with the place underlined.  At the prompt and in Lisp strings the place is in what the user wrote (`*prompt-text*`).
- `type/type-error-handlers.mumble`: a mismatch is reported at the smallest expression that is wrong, with both types; missing instances, missing constraints, missing arguments and not-a-function have messages of their own.  A definition that fails keeps its signature, so its uses are not reported too.
- `top/suggest.mumble` (new): "Perhaps you meant" for names, fields, methods and modules, and the import that would bring a common name.
- `parser/parser-errors.mumble`: what was found, and hints for indentation and for definitions in `do`.

3.7, run-time errors:
- `type/call-stacks.mumble` (new): `HasCallStack` is `?callStack :: CallStack`, solved as in GHC: the use's place pushed on the enclosing binding's stack, or on the empty one.  A program's uses of `error` and `undefined` become `primErrorAt TEXT`, those of `head`, `tail`, `last`, `init`, `!!`, `read` and `fromJust` functions that take TEXT too (`*located-functions*`).  Without PreludeModern (plain Haskell 98) TEXT is the one use's place.
- `lib/haskell98/GHC/Stack.hs`, `PreludeModern.hs`: the real `CallStack` and `SrcLoc`.
- `cfn/pattern.mumble`, `prec/scope.mumble`, `tdecl/instance.mumble`: failed matches, record updates, missing fields and methods, and `do` patterns have GHC's texts and a place.  `Control.Exception` tells the exception types by these texts, as before.
- `backend/strictness.mumble`: a value or function that never ends is a warning when compiling and `<<loop>>` when running, not an error and a program that runs all the same.  Likewise an export that is not in scope, an unknown name in `hiding` and an unused signature.
- `command-interface/batch.mumble`: an uncaught error is `PROGRAM: MESSAGE`, with the source line of the first place it names if the file can be read.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Call stacks as GHC's | yes | `runtime-errors/call-stacks`, `failures`: GHC 9.4.7's output |
| 2 | Compile errors show line, cause, suggestion | yes | 27 tests in `tests/haskell98/errors/`, `repl/errors` |
| 3 | No other test newly fails | yes | doc/harness/baselines.md |
| 4 | No slower | yes | below |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98
tools/conformance/ghc_testsuite.py -v -j 4 -t 60
```
The `.stdout` files are GHC 9.4.7's.  The `.stderr` files are our own messages, read one by one: GHC words them differently.

A loop that calls `head` and `tail` 20 million times allocates what it did before.  The first version made the location's string at each call and ran seven times slower; `primSharedString` makes it once.  Compiling with an empty cache (containers and parsec, 65 s) takes 3% longer.

## Deviations from the roadmap
YHS-3.9 is new.

## Known gaps / follow-ups
- `show` of a caught `ErrorCall` is the message without the stack, as in recent GHCs; GHC 9.4 adds it.
- A pattern synonym's own `HasCallStack` is not pushed where it builds a value (T19289).
- A record field with `HasCallStack` in its own type does not push its use.
- A function's failed match names where its equations begin; GHC gives the span of all of them.
- `Data.Map.!` and other library functions give no place in the program.
