# YHS-0.7b — CCL host support

- **Status:** review
- **Branch:** ticket/YHS-0.7b-ccl
- **Builder:** Codex
- **Date:** 2026-12-01

## What changed
- `Makefile`: accepts `LISP=ccl`, invokes Clozure CL, and builds CCL launchers.
- `src/mumble/cl-setup.lisp`, `cl-config.lisp`, `cl-support.lisp`,
  `cl-definitions.lisp`, `cl-types.lisp`, `cl-structs.lisp`: recognize CCL and
  use its ANSI Common Lisp facilities; provide process, environment, weak
  reference and exit helpers.
- `tools/build/launcher.lisp`, `tools/build/start.lisp`: use CCL's argument
  interface and load ASDF before UIOP references.
- `doc/plans/PORTABILITY.md`: records CCL verification and limitations.
- `doc/harness/TICKETS.md`: tracks YHS-0.7b.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | CCL is a supported `make LISP=...` host and builds the Haskell 98 image. | yes | `make LISP=ccl` completed on Clozure CL 1.14 darwinarm64. |
| 2 | CCL builds the Haskell 1.2 image. | yes | `make LISP=ccl haskell-1.2` completed. |
| 3 | Runtime smoke and focused host operations work. | yes | Haskell 98 hello output matched fixture; `capi-value.hs`, `base-refs.hs`, `weak-pointers.hs` passed through `tests/run-tests`. |
| 4 | Preserve SBCL regression behavior. | yes | `make test`: 925 passed; Haskell 1.2: 20 passed. |

## How I tested
```sh
XDG_CACHE_HOME=/private/tmp/yhs-ccl-cache \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-ccl-unit-cache \
  tools/bound 900 make LISP=ccl

XDG_CACHE_HOME=/private/tmp/yhs-ccl-cache \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-ccl-unit-cache \
  tools/bound 900 make LISP=ccl haskell-1.2

XDG_CACHE_HOME=/private/tmp/yhs-ccl-cache \
  YALE_HASKELL_CACHE_DIR=/private/tmp/yhs-ccl-unit-cache \
  tools/bound 120 build/ccl/haskell98/yale-haskell tests/haskell98/smoke/hello.hs

# With bin/yale-haskell temporarily linked to the CCL image; trap restored
# the original tracked SBCL symlink after each run.
tools/bound 1800 tests/run-tests -t 600 -v \
  tests/haskell98/lib/capi-value.hs \
  tests/haskell98/lib/base-refs.hs \
  tests/haskell98/lib/weak-pointers.hs
```

Both CCL images built. The smoke program printed the fixture's expected output.
All three focused Haskell 98 tests passed. The CCL Haskell 1.2 test programs
also passed after correcting CCL's process-exit `fresh-line`; the harness
reported 19 passed and 1 failed (its final three CLI info checks and all
Haskell 1.2 cases passed). In `src/cli/cli.lisp`, `save-executable` and the call that
uses it are `#+sbcl`; `batch-build` records a save request on CCL, but CCL has
no image-save step, so the CLI returns success without creating `-o`'s path.
Supporting that mode needs a separate executable or launcher design. The
ordinary CCL compiler launcher works.

SBCL regressions passed: `make test` reported 925 passed, and
`tests/run-tests tests/haskell-1.2` reported 20 passed.

## Environment notes
The scratch worktree linked its ignored `ocicl/` directory to the installed
dependencies in the original checkout. Cache directories were under
`/private/tmp`. The tracked `bin/yale-haskell` symlink was restored to its
original SBCL target after CCL harness runs.

## Deviations from the roadmap
CCL was listed as a next step in `doc/plans/PORTABILITY.md`, but had no roadmap
ticket. This ticket was scoped to host build and feature support; it does not
claim a full CCL suite baseline or standalone `-o` executable support.

## North-star hooks
No compiler phase boundaries, flags, interface formats, or cache keys changed.
The non-SBCL launcher continues to be the build product.

## Known gaps / follow-ups
- The runner's `build -o` standalone executable check fails because CCL emits
  no file at the requested path; support for that mode may need a separate
  executable/launcher design ticket.
- No full CCL Haskell 98 test-suite count is claimed.

## Questions for the reviewer
- None.
