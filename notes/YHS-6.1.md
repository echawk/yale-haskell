# YHS-6.1 — Performance baseline

- **Status:** done
- **Branch:** ticket/YHS-6.1-performance-baseline
- **Builder:** Claude
- **Date:** 2026-12-29

At the owner's request (2026-12-29) this comes before GATE-5, and covers what the baseline showed at once: benchmarks to find what is slow, and the worst of it fixed.

## What changed
- `bench/compare-nofib`: runs nofib with Yale Haskell and GHC (-O0 and -O2) and writes a table; `--no-ghc`, `--yale EXE`, `--suite NAME`, `-o FILE.tsv`. `tools/conformance/nofib.py` gives it the staged programs and their arguments.
- `backend/optimize.mumble`: computations stay shared (the four cases in bench/RESULTS.md); applications go into `seq` and `if`; the optimizer's `seq` with its two arguments is the primitive at once.
- `backend/call-arity.mumble` (new): see its header.
- `prelude/PreludeCore.hs`: Ix for tuples in ordinary code; `rangeSize` for Int, Integer and Char.
- `runtime/handle-prims.mumble` (`init-gc-aging`), `runtime/runtime-utils.mumble` (`force-thunk-slowly`, `clear-stack-below`): when generation 0 is promoted, and stale stack words.
- `csys/unit-cache.mumble`, `parser/cpp.mumble`: `-I`, `-D` and `--cpp` belong to the program's own units' cache key, not the library's.
- `import-export/init-modules.mumble`: names that this Prelude exports and base's does not (`Ix`, `Array`, `Complex`, `Ratio`, `log1p` ...) are hidden from `import Prelude hiding (...)` too; a program's own `:+` was ambiguous.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | A dated section with `bench/compare-ghc -n 3` | yes | bench/RESULTS.md, 2026-12-29 |
| 2 | Allocation for LambdaPi, Mini-TT and cubicaltt | no | not on this machine; nofib's 99 programs are there instead |
| 3 | One quiet session | mostly | the nofib runs shared the machine with two test processes; CPU times, and the best of three where it mattered |

## How I tested
```sh
tests/run-tests -j 4 tests/haskell98                      # 1,089 passed; system/directory fails only as root
tools/conformance/ghc_testsuite.py -v -j 4 -t 90          # 803 of 1,054, as before
bench/compare-nofib -n 1 -t 20 --suite imaginary --suite spectral --suite real --suite gc
bench/compare-ghc -n 3
```
New tests, with GHC's output: `language/sharing-kept`, `language/call-arity`, `language/prelude-hiding-extras`, `lib/ix-tuples`.

## Known gaps / follow-ups
- Full laziness: YHS-6.5.
- A Double in an STRef or a loop's state is boxed (kahan, mandel, integrate).
- The first use of a library module compiles it: up to 40 s for Control.Monad.State and what it needs, once per build.
- A literal table of 40,000 conses takes SBCL a minute to compile (GHC's quotRem2Large).

## Questions for the reviewer
None.

**Correction (2026-12-29):** `clear-stack-below` cleared the words below the stack pointer on every processor. SBCL's control stack grows upward on arm64, so there it cleared the running frame, and every program ended in a memory fault on a Mac (the first Mac run in CI since 2026-12-23). It is done on x86 only now; on arm64 a word left in a frame may keep a list alive for longer, as before YHS-6.1.
