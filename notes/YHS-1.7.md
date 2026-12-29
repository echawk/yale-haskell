# YHS-1.7 — Lint of FLIC and GRIN after every pass

- **Status:** done
- **Branch:** ticket/YHS-1.7-flic-grin-lint (on YHS-6.1)
- **Builder:** Claude
- **Date:** 2026-12-29

The owner asked for more assurance that each part of the compiler does what we think it does. YHS-1.3 checks types right after `cfn`. This checks the untyped code from there to the Lisp compiler, where the optimizer works.

## What changed
- `flic/lint-flic.mumble`: after `ast-to-flic`, after each of the optimizer's passes, and after strictness analysis. Variables in scope and bound once, no expression in two places, a `return-from` inside its block, fields and arguments within their arity, calls marked saturated that are.
- `grin/grin-lint.mumble`: after lowering and after the GRIN optimizations. No value that may be a thunk where an evaluated one is needed; scopes, labels and numbers of arguments.
- A fault stops the compilation with the pass and the definition: `Lint after optimizer pass 10, in SHARED25838: o is not in scope.`
- `scripts/check.sh` sets `YALE_HASKELL_LINT=1`, so every test tests the passes, in CI too. It costs 3% of the compile time.
- `tests/embed/lint.lisp`: ten pieces of wrong code, each found.

## What it found
- The optimizer inlined `seq` as a function where a match with a bang pattern leaves a block from its second argument. The argument was bound outside the block for a pass. Later passes happened to mend it. `seq` with two arguments is the primitive at once now (YHS-6.1).
- While full laziness was written (YHS-6.5): an expression bound outside its variables' scope, at the pass that did it.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | The library and tests/haskell98 compile clean | yes | `YALE_HASKELL_LINT=1 tests/run-tests -j 4 tests/haskell98`, empty unit cache |
| 2 | Each check fails on code that is wrong in its way | yes | `tests/embed/lint.lisp` |

## Known gaps / follow-ups
- Types after the core: YHS-1.3's spike. These checks do not see an Int taken for a list.
- Cost: `sharing-kept` (YHS-6.1) counts evaluations; `metamorphic.py` could compare allocation with the passes on and off.
- The results of other modules' functions count as evaluated or not, as needed.
