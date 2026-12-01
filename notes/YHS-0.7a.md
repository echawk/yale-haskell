# YHS-0.7a — ECL `ffi-c-value` portability

- **Status:** review
- **Branch:** ticket/YHS-0.7a-ecl-c-value
- **Builder:** Codex
- **Date:** 2026-12-01

## What changed
- `src/compiler/backend/interface-codegen.mumble`: replaced direct SBCL environment, PID and subprocess calls with the Mumble host helpers.
- `src/mumble/cl-definitions.lisp`: added portable captured-process support and host helpers for weak pointers, fd waiting and pipe creation.
- `src/ffi/ffi-runtime.lisp`: switched C stub compilation to UIOP's portable process API.
- `src/base/base-runtime.lisp`: routes host-specific operations through the Mumble helpers; SBCL keeps compare-and-swap while non-SBCL hosts use the documented one-thread fallback.
- `src/base/posix-runtime.lisp`: completed the non-SBCL stand-in package exports required by the current POSIX runtime.
- `doc/plans/PORTABILITY.md`: recorded the ECL repair and measured checks.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | ECL builds the current Haskell 98 image without reading SBCL-only package references. | yes | `make LISP=ecl` completed and built `build/ecl/haskell98/yale-haskell`. |
| 2 | C API value and C header imports retain their output on ECL and SBCL. | yes | ECL direct `capi-value.hs` output matched expected; ECL `capi-header-function.hs` passed; SBCL CAPI test run passed 6 checks. |
| 3 | Host-specific code stays behind Mumble host helpers and the existing host conditionals. | yes | Reviewed the diff; no new bare SBCL APIs remain in `interface-codegen.mumble` or `base-runtime.lisp`. |

## How I tested
```sh
tools/bound 1800 env XDG_CACHE_HOME=/private/tmp/yhs07-asdf-cache-ecl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-ecl make LISP=ecl

tools/bound 600 env YALE_HASKELL_LISP=ecl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-ecl \
  bin/yale-haskell tests/haskell98/lib/capi-value.hs

tools/bound 1200 env YALE_HASKELL_LISP=ecl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-ecl \
  tests/run-tests -t 600 -v tests/haskell98/ffi/capi-header-function.hs

tools/bound 1800 env YALE_HASKELL_LISP=ecl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-ecl \
  tests/run-tests -t 600 -v tests/haskell98/lib/weak-pointers.hs \
  tests/haskell98/lib/base-refs.hs

env XDG_CACHE_HOME=/private/tmp/yhs07-asdf-cache-sbcl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-sbcl \
  tests/run-tests -t 300 -v tests/haskell98/lib/capi-value.hs \
  tests/haskell98/ffi/capi-header-function.hs

env XDG_CACHE_HOME=/private/tmp/yhs07-asdf-cache-sbcl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-sbcl \
  tools/bound 900 make test

env XDG_CACHE_HOME=/private/tmp/yhs07-asdf-cache-sbcl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-sbcl make haskell-1.2

env XDG_CACHE_HOME=/private/tmp/yhs07-asdf-cache-sbcl \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs07-cache-sbcl \
  tests/run-tests tests/haskell-1.2
```

Results:
- ECL image build passed.
- ECL `capi-value.hs` printed `2147483647`, `-1`, `True` as expected. Its direct run took longer than the test harness's default 120-second limit, so it was bounded at 600 seconds.
- ECL `capi-header-function.hs`, `weak-pointers.hs` and `base-refs.hs` each passed. The harness's extra standalone `yale-haskell build -o` check fails on ECL because it does not produce the requested executable; this is outside these focused test results.
- SBCL CAPI run: 6 passed, 0 failed. After the final host compare-and-swap change, the current SBCL suite passed 941 tests with 0 failures; Haskell 1.2 passed 20 tests with 0 failures.
- ABCL image build passed with `XDG_CACHE_HOME=/private/tmp/yhs07-asdf-cache-abcl`. Focused ABCL programs hit the already documented 32-bit `Int` overflow before exercising the host helpers; ABCL behavior is not claimed here.

## Environment notes
- In this sandbox, use `XDG_CACHE_HOME` and `YALE_HASKELL_CACHE_DIR` under `/private/tmp` so ASDF and the compiler unit cache do not write under `~/.cache`.
- ECL is 26.5.5; ABCL is 1.9.2; SBCL is 2.6.10.

## Deviations from the roadmap
The initial failure in the C API value compiler exposed additional unguarded SBCL calls when the ECL image proceeded to load. The fix includes those build blockers but does not claim a full ECL suite baseline. Non-SBCL fd readiness and pipe creation report unsupported operation, consistent with the documented portability limits.

## North-star hooks
The interface format, command-line flags, optimizer controls and cache keys are unchanged. Host-specific calls are behind Mumble helpers.

## Known gaps / follow-ups
- Collect the full ECL and ABCL current-suite counts under YHS-0.7 after the ECL baseline fix is reviewed.
- ECL's standalone `-o` executable path remains unsupported or failing in the test runner.
- Full ABCL runtime coverage remains affected by the known 32-bit `Int` range.

## Questions for the reviewer
- None.
