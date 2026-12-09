# Review: YHS-0.1b — Linux SBCL stack-overflow exit status

- **Verdict:** approve
- **Reviewer:** Codex
- **Date:** 2026-12-09
- **Commit reviewed:** `25de65d`

## Verification

- Built a fresh archive of the ticket on macOS with SBCL 2.6.11 and copied
  the existing ocicl dependencies into the scratch checkout. The shared
  build contained SBCL 2.6.10 FASLs. The scratch build initially tried to
  cache dependencies outside the checkout because ocicl was a symlink.
  With the dependencies copied into the checkout, `make` completed.
- Ran `tests/run-tests -v tests/haskell98/system/stack-overflow.hs` on the
  scratch image with `YALE_HASKELL_STACK_MB=8` and a fresh unit cache. The
  regression and four CLI probes passed (5 passed, 0 failed).
- Compiled the regression with GHC 9.14.1 and `-O0 -rtsopts`. Running it
  with `+RTS -K64k -RTS` returned 2 and matched the checked-in stdout.
- Independently injected faults in an SBCL worker thread. Relative to the
  raw stack start, offset −1,048,576 returned 2, and offsets −1,048,577
  and +1,048,577 returned 1. The two outside offsets exercise both sides
  of the existing proximity window.
- Checked `git diff --check`, runtime load order, and SBCL gating.
  The change introduces no flags, interface changes, suppressions, or
  new dependencies. Confirmed the merged tree matched the tested ticket.

The user's shared-machine preference limited local work to the build and
focused checks. The full suites, Haskell 1.2, and the post-change Linux
end-to-end case were not rerun locally. The builder's Linux SBCL 2.6.10 probe
covered the corrected fallback directly. YHS-0.1 remains open pending the
Ubuntu and macOS CI result after the human pushes `ng`.

## Required changes

None.

## Roadmap amendments

None.
