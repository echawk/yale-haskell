# YHS-0.9 — Hermetic build check

- **Status:** review
- **Branch:** `ticket/YHS-0.9-hermetic-build-check`
- **Builder:** Codex
- **Date:** 2026-12-01

## What changed
- `tools/build/image.lisp`: map ASDF compile outputs into a path-preserving cache below `build/sbcl/asdf-cache/` before loading build systems.
- `doc/ASDF-PORTING.md`: document the cache location and cleanup behavior.
- `doc/harness/TICKETS.md`: mark this ticket for review.

## Acceptance criteria
| # | Criterion (from roadmap) | Met? | Evidence |
|---|---|---|---|
| 1 | Determine whether `make` reuses compiled files outside the repository. | yes | Unmodified `make clean && make` failed at the image step when ASDF attempted to write `~/.cache/common-lisp/sbcl-2.6.10-macosx-arm64/...`; ASDF's default output translation confirmed this path. |
| 2 | If yes, direct build outputs under `build/` or document the exact cache and clearing procedure. | yes | `tools/build/image.lisp` maps ASDF outputs to `build/sbcl/asdf-cache/`; image log wrote FASLs under that tree. `make clean` removed the cache. |
| 3 | Measure clean `make` time after `make clean` with external cache cleared. | yes | Fresh post-change `make clean && /usr/bin/time -p make`: **185.60 s real**. YHS-0.7 ECL/ABCL suites were running concurrently, so this is a valid cold-build measurement under contention, not a quiet-machine baseline. |

## How I tested
```sh
# Pre-change cold baseline, using a fresh scratch ASDF cache because the
# machine's ~/.cache/common-lisp was not writable from this worktree.
make clean
ASDF_OUTPUT_TRANSLATIONS='(:output-translations :ignore-inherited-configuration (t "/private/tmp/yhs09-baseline-asdf/"))' /usr/bin/time -p make

# Post-change cold build with ASDF using the normal configuration.
make clean
/usr/bin/time -p make
find build/sbcl/asdf-cache -name '*.fasl' | wc -l
make clean
test ! -e build/sbcl/asdf-cache
```

The pre-change scratch-cache build succeeded in **14.65 s real**. The post-change build succeeded and produced **195 FASLs** in the local cache. The final `make clean` check printed `ASDF cache removed by make clean`. An initial no-override pre-change build failed because it could not create the host cache directory, confirming that builds depended on an external write location.

## Environment notes
SBCL 2.6.10 on Apple arm64. The pinned `ocicl/` directory was copied from the main checkout into this isolated worktree. YHS-0.7 ECL/ABCL suites ran concurrently during the final clean build; measured wall time is contention-affected. The final build used no ASDF environment override and created no cache outside the worktree. `make test` and the Haskell 1.2 suite were not run; this ticket changes only image-build cache placement, and `make` itself passed.

## Deviations from the roadmap
None. The baseline was taken with a fresh scratch ASDF cache because the default host cache was unwritable in this environment; the post-change acceptance measurement used the normal ASDF environment after `make clean`.

## North-star hooks
No north-star hooks are affected. ASDF FASLs remain outside compiler-unit cache semantics and are removed by `make clean`.

## Known gaps / follow-ups
- The measured 185.60 s cold build was under concurrent host-suite load; a quiet-machine timing can be taken later for comparison.

## Questions for the reviewer
- None.
