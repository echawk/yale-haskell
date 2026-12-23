# YHS-3.4c — Faults that GHC's testsuite found (with YHS-3.4d)

- **Status:** review
- **Branch:** ticket/YHS-3.4c-equal-variables, ticket/YHS-3.4d-compiler-crashes
- **Builder:** Claude
- **Date:** 2026-12-23

## What changed
3.4c:
- `parser/type-parser.mumble`: `instance (Num a, Num b, a ~ b) => ..` puts one variable in the place of the other.  The constraint left on it is a plain one, not a second dictionary parameter that the callers did not pass in the same place (T2985: wrong results).
- `cfn/pattern.mumble`: a dictionary that a constructor brings is bound before the patterns after it, when one of them calls a method: a literal, or n+k (gadt2: rejected).

3.4d:
- `parser/module-parser.mumble`: the head of a standalone deriving declaration may be in parentheses, `deriving instance (Eq (T Int))` (T4235: the compiler stopped).
- `tdecl/instance.mumble`: `instance (C a b, Num b) => Num a` stopped the compiler (T5759), which looked for the Eq and Show instances of a type constructor that such an instance has not.
- `type/dictionary.mumble`, `util/type-utils.mumble`: that instance's default methods want `Num a` themselves.  The dictionary for it left out the multi-parameter constraints, so calling one, `x - y`, read memory that was not a dictionary.  At a variable of the enclosing binding's signature the instance is now used as at any type, with its whole context (`rigid-catch-all-instance`).  The same makes `instance C a`, with no context, usable at such a variable.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | T2985, gadt2, T5759 and T4235 pass | yes | `tools/conformance/ghc_testsuite.py` |
| 2 | No other test newly fails | yes | doc/harness/baselines.md |
| 3 | Regression tests | yes | `language/instance-equal-variables`, `existential-literal-patterns`, `standalone-deriving-parens`, `instance-every-type-fundep` |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98
tools/conformance/ghc_testsuite.py -v -j 4 -t 60
tools/conformance/metamorphic.py -j 3 <the new tests>
```
Expected outputs are GHC 9.4.7's.

## Deviations from the roadmap
None.

## Known gaps / follow-ups
- `h :: (Container a b, Num b) => a -> a; h x = x * 2`, with the instance above, compiles; GHC finds the instance and the given `Num b` ambiguous and rejects it.
