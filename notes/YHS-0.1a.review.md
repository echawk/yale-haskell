# YHS-0.1a review

Verdict: approved, merged into `ng` with `--no-ff`.

Checked on macOS (SBCL 2.6), 2026-12-02, branch at f01f41e:

- `make test`: 941 passed, 0 failed.
- `make haskell-1.2` and `tests/run-tests tests/haskell-1.2`: 20 passed.
- `sb-vm:*control-stack-start*` is thread-local (a new thread sees its own
  value), so the 1 MB window is measured against the `yale-haskell` thread's
  stack.
- Reviewer change f01f41e: the fault address is read with the exported
  `sb-sys:system-condition-address`, not the internal slot `sb-kernel::address`.
- `sb-sys:` use stays behind `#+sbcl`, as the existing
  `sb-kernel::control-stack-exhausted` clause in the same file does.

Not verified: the Linux path. No Linux machine was available. The next CI run
on `ng` (after the human pushes) confirms or refutes it. If
`system/stack-overflow` still fails there, log the fault address and the
thread's control-stack bounds in CI.
