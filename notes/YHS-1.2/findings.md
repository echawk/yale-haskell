# YHS-1.2 — Findings of the full safe run

2026-12-22, SBCL 2.6.10, Linux x86-64, `ng` with YHS-1.1 but without YHS-1.4, 2.4 and 2.5a/b.

| Suite | Passed | Failed |
|---|---|---|
| `tests/haskell98` | 933 | 1 |
| `tests/haskell-1.2` | 28 | 0 |

(Counts include the runner's own probes.)

| Failing test | First error | Cause |
|---|---|---|
| `haskell98/system/directory.hs` | a file without read permission is readable | The run was as root. It fails the same way in the usual build as root. |

**No miscompilation was found, so there is no YHS-1.2a.**

## False alarms, for whoever adds a check

An earlier version of the checks also refused a thunk as an *evaluated* value (strict parameters, `unbox`, one-tuples). 58 tests failed, all wrongly: a type whose one constructor has one field is represented by that field, so an evaluated `Box t` may be the thunk `t`. Its laziness is GHC's. A check is right only where a value is taken apart as a pair, a list cell or a tagged constructor.
