# YHS-6.8 — Code written for any monad

- **Status:** done
- **Branch:** ticket/YHS-6.7-sized-integers (with YHS-6.7)
- **Builder:** Claude
- **Date:** 2026-12-29

nofib's lambda, an interpreter in a class of monads, took 9 times GHC's time. Specialized to State it still looked its `>>=` up in dictionaries, and each of its functions returned a closure.

## What changed
- `backend/optimize.mumble`, `constant-dictionary-field`: a method of a superclass, taken from the dictionary of an instance that is known (`instance EvalEnvMonad (State Env)`'s Monad, a call of State's instance), is found while compiling, and inlined like others.
- `backend/group-arity.mumble` (new, part of the optimizer `arity`): see its header. Functions at the top level that return functions and call each other take the argument themselves.
- `optimize-coerce`: methods from GeneralizedNewtypeDeriving were hidden behind `primUnsafeCoerce`, the identity; they are inlined as the inner type's are.
- `backend/call-arity.mumble`: `ca-apply` goes through case-blocks.

## Decisions
- A function is raised only if every branch does no work before the argument comes, on the assumption that the other raised functions do none: `f n = let t = expensive n in \ x -> ..` stays as it is, and so does what calls it (lambda's `eval`, through `withEnv`).

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | A measured gain, nothing much slower | yes | bench/RESULTS.md, same day |
| 2 | Work is not repeated | yes | `language/group-arity` counts it |
| 3 | The same results with the pass on and off | yes | metamorphic and fuzz runs, in the review |
