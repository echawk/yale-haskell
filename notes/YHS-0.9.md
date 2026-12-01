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

# Post-build suites, with a scratch unit cache.
YALE_HASKELL_CACHE_DIR=/private/tmp/yhs09-unit-cache /usr/bin/time -p make test
YALE_HASKELL_CACHE_DIR=/private/tmp/yhs09-unit-cache tools/bound 900 \
  /usr/bin/time -p make test
YALE_HASKELL_CACHE_DIR=/private/tmp/yhs09-unit-cache tests/run-tests -v -j 1 \
  tests/haskell98/ffi/byte-array-arg.hs \
  tests/haskell98/language/derived-read-large-record.hs \
  tests/haskell98/language/lowercase-pragmas.hs
YALE_HASKELL_CACHE_DIR=/private/tmp/yhs09-unit-cache make haskell-1.2
YALE_HASKELL_CACHE_DIR=/private/tmp/yhs09-unit-cache /usr/bin/time -p \
  tests/run-tests tests/haskell-1.2
```

The pre-change scratch-cache build succeeded in **14.65 s real**. The post-change build succeeded and produced **195 FASLs** in the local cache. The final `make clean` check printed `ASDF cache removed by make clean`. An initial no-override pre-change build failed because it could not create the host cache directory, confirming that builds depended on an external write location.

## Environment notes
SBCL 2.6.10 on Apple arm64. The pinned `ocicl/` directory was copied from the main checkout into this isolated worktree. YHS-0.7 ECL/ABCL suites ran concurrently during the final clean build; measured wall time is contention-affected. The final build used no ASDF environment override and created no cache outside the worktree. Unit caches for the suites were isolated at `/private/tmp/yhs09-unit-cache`; no host suite was running during the last full Haskell 98 retry.

Validation results:
- `make test` first reported **922 passed, 3 failed** after 2087.40 s real while host suites were running. The failures were 120 s timeouts for `byte-array-arg.hs`, `derived-read-large-record.hs` and `lowercase-pragmas.hs`.
- Re-running those three cases together with `-j 1` passed: **7 passed, 0 failed** in 59.11 s, including four CLI probes. An isolated retry of `derived-read-large-record.hs` also passed: **5 passed, 0 failed** in 99.74 s, including four CLI probes. An isolated FFI retry passed **5/5**.
- The Haskell 1.2 build succeeded; its suite reported **20 passed, 0 failed** in 7.16 s.
- An earlier quiet full `make test` retry (no ECL/ABCL suite active) reported **940 passed, 1 failed** in 655.21 s. Its only failure was the 120 s timeout for `derived-read-large-record.hs`, despite the focused retries passing. This result was superseded by the final bounded quiet retry below, which passed the full suite.
- Final bounded quiet retry: `YALE_HASKELL_CACHE_DIR=/private/tmp/yhs09-unit-cache tools/bound 900 /usr/bin/time -p make test` reported **941 passed, 0 failed, 0 expected failures, 0 unexpected passes** in 674.00 s real (319.93 user, 132.51 sys). It completed within the 900 s bound with no host suite running.

## Deviations from the roadmap
None. The baseline was taken with a fresh scratch ASDF cache because the default host cache was unwritable in this environment; the post-change acceptance measurement used the normal ASDF environment after `make clean`.

## North-star hooks
No north-star hooks are affected. ASDF FASLs remain outside compiler-unit cache semantics and are removed by `make clean`.

## Known gaps / follow-ups
- Earlier full-suite retries timed out on `derived-read-large-record.hs`, although the focused test passed. The final quiet bounded full-suite retry passed all 941 tests.
- The measured 185.60 s cold build was under concurrent host-suite load; a quiet-machine timing can be taken later for comparison.

## Questions for the reviewer
- None.
