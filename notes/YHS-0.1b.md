# YHS-0.1b — Linux SBCL stack-overflow exit status

- **Status:** review
- **Branch:** `ticket/YHS-0.1b-linux-stack-overflow`
- **Builder:** Codex
- **Date:** 2026-12-09

## What changed

The [Dec 2 Ubuntu CI log](https://github.com/echawk/yale-haskell/actions/runs/46970514029/job/143783512402)
shows `system/stack-overflow.hs` exiting with status 1 because
`MUMBLE-USER::INTEGERP` is undefined. The same fallback used unqualified
`progn` and compared a raw fault address with SBCL's tagged control-stack
boundary. Use Mumble's `integer?` and `begin` and decode the boundary in the
runtime. The existing proximity window and batch diagnostics are preserved.

## Acceptance evidence

| Criterion | Evidence |
|---|---|
| Reproduce the failing fallback | The old batch definitions exited 1 with `MUMBLE-USER::INTEGERP` undefined on Ubuntu x86-64 under SBCL 2.6.10. |
| Report stack exhaustion as exit 2 | The corrected definitions printed `yale-haskell: stack overflow` and exited 2 for an injected fault eight bytes below the thread's raw stack boundary. |
| Preserve unrelated memory-fault behavior | An injected fault at address 1 printed `yale-haskell: Unhandled memory fault at #x1.` and exited 1. |
| Existing end-to-end stack-overflow regression | The pre-change macOS image passed `tests/run-tests -v tests/haskell98/system/stack-overflow.hs` (5 passes including CLI probes). The post-change end-to-end run is pending. |

## How I tested

The focused probe loaded the repository's Mumble definitions and the runtime
classifier and batch handler directly from source. It invoked
`exit-with-batch-status` in an SBCL worker thread and signaled
`sb-sys:memory-fault-error` with each address. The probe ran on macOS SBCL
2.6.11 and in a disposable Ubuntu x86-64 container with CI's SBCL 2.6.10.

## Environment and deviations

The macOS baseline used an isolated unit cache. The Linux probe used read-only
mounts and no dependency installation. At the user's request to limit load on
the shared computer, the container build was stopped and full local suites
were deferred. The existing Haskell regression should be checked on the next
Ubuntu CI run after review and integration. Haskell 1.2 remains unverified
with this change.

## North-star hooks

None affected.
