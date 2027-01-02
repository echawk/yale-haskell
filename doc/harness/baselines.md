# Baselines

Dated counts, each with the command that gives it (roadmap YHS-0.8).  A gate
compares its own numbers with this table.  Only the rows below are filled in;
the others of YHS-0.8 (`extensions.py`, `nofib.py`, the real-world runners)
are still to be added.

Host unless noted: Linux x86-64, 4 cores, SBCL 2.6.10.

| Date | Measure | Result | Command | Wall time |
|---|---|---|---|---|
| 2026-12-22 | haskell98 / haskell-1.2 / embed | 937 / 28 / 2 passed, 0 failed | `scripts/check.sh -j 4 -t 200` | 5 min |
| 2026-12-23 | GHC testsuite, `ng` at e090e30 | 599 of 1,054 PASS; COMPILE 284, WRONG 102, RUNTIME 56, TIMEOUT 7, EXIT 6; SKIP 92 | `tools/conformance/ghc_testsuite.py -v -j 4 -t 60` | 25 min |
| 2026-12-23 | GHC testsuite, with YHS-3.3 to YHS-3.4b | 700 of 1,054 PASS; COMPILE 206, WRONG 90, RUNTIME 44, TIMEOUT 9, EXIT 5; SKIP 92 | the same | 25 min |
| 2026-12-23 | GHC testsuite, with YHS-3.4c and YHS-3.4d | 712 of 1,054 PASS; COMPILE 197, WRONG 91, RUNTIME 40, TIMEOUT 9, EXIT 5; SKIP 92; none that passed before fails | the same | 7 min |
| 2026-12-23 | GHC testsuite, with YHS-3.7 and YHS-3.9 | 715 of 1,054 PASS; COMPILE 197, WRONG 88, RUNTIME 40, TIMEOUT 9, EXIT 5; SKIP 92; none that passed before fails.  T10845, fixed after that run, was counted as passing (716) but the runner compared a place with the source's full path: it counts from the next row on | the same | 10 min |
| 2026-12-23 | GHC testsuite, with YHS-3.8 | 718 of 1,054 PASS; COMPILE 195, WRONG 88, RUNTIME 38, TIMEOUT 10, EXIT 5; SKIP 92; none that passed before fails | the same, with the source's directory taken out of the output | 10 min |
| 2026-12-23 | GHC testsuite, with YHS-3.10 | 720 of 1,054 PASS; COMPILE 195, WRONG 87, RUNTIME 38, TIMEOUT 9, EXIT 5; SKIP 92; none that passed before fails | the same | 10 min |
| 2026-12-24 | GHC testsuite, with YHS-3.11 to YHS-3.14 | 775 of 1,054 PASS; COMPILE 138, WRONG 93, RUNTIME 34, TIMEOUT 9, EXIT 5; SKIP 92.  throwto002 and threadstatus-9333, which passed before, are flaky (below) | the same, `-t 90` | 10 min |
| 2026-12-24 | GHC testsuite, with YHS-3.15 | 794 of 1,054 PASS; COMPILE 117, WRONG 94, RUNTIME 35, TIMEOUT 9, EXIT 5; SKIP 92.  conc016, whose own text calls it non-deterministic, failed in the run and passes alone; throwto002 and threadstatus-9333 pass again | the same | 10 min |
| 2026-12-25 | GHC testsuite, with YHS-3.16 | 803 of 1,054 PASS; COMPILE 111, WRONG 96, RUNTIME 35, EXIT 5, TIMEOUT 4; SKIP 92.  threadstatus-9333 (timing) failed; conc016 and conc034 passed | the same | 10 min |
| 2026-12-29 | GHC testsuite, with YHS-3.17 | 842 of 1,054 PASS; COMPILE 91, WRONG 86, RUNTIME 26, EXIT 5, TIMEOUT 4; SKIP 92; none that passed before fails | the same | 10 min |
| 2026-12-29 | GHC testsuite, with YHS-3.26 | 874 of 1,054 PASS; COMPILE 65, WRONG 82, RUNTIME 25, EXIT 6, TIMEOUT 2; SKIP 92; none that passed before fails | the same | 8 min |
| 2026-12-30 | GHC testsuite, with YHS-6.14 and YHS-1.10 | 875 of 1,054 PASS; COMPILE 64, WRONG 82, RUNTIME 25, EXIT 6, TIMEOUT 2; SKIP 92; of those that passed before, `unpack_sums_6` fails or passes by chance (it compares two running times) | the same | 8 to 12 min |
| 2026-12-30 | GHC testsuite, with YHS-1.19 | 890 of 1,054 PASS; COMPILE 49, WRONG 84, RUNTIME 24, EXIT 6, TIMEOUT 1; SKIP 92; `unpack_sums_6` (a race of two timings) failed | the same | 10 min |
| 2026-12-30 | GHC testsuite, with YHS-1.20 | 892 of 1,054 PASS; COMPILE 49, WRONG 83, RUNTIME 23, EXIT 6, TIMEOUT 1; SKIP 92; `threadstatus-9333` (timing, below) failed, as it does with YHS-1.19 on a loaded machine | the same | 5 min |
| 2026-12-31 | GHC testsuite, with YHS-1.30 | 908 of 1,054 PASS; COMPILE 46, WRONG 73, RUNTIME 20, EXIT 6, TIMEOUT 1; SKIP 92 | the same | 5 min |
| 2027-01-02 | GHC testsuite, with YHS-1.41 | 916 of 1,054 PASS; COMPILE 42, WRONG 72, RUNTIME 19, EXIT 4, TIMEOUT 1; SKIP 92; of those that passed in the run before, `threadstatus-9333` (timing, below) failed | the same | 3 min |
| 2027-01-02 | GHC testsuite, with YHS-1.43 | 918 of 1,054 PASS; COMPILE 42, WRONG 70, RUNTIME 19, EXIT 4, TIMEOUT 1; SKIP 92; none that passed in the run before failed | the same | 3 min |
| 2027-01-02 | GHC testsuite, with YHS-1.44, in the library image | 916 of 1,054 PASS; COMPILE 42, WRONG 71, RUNTIME 19, EXIT 5, TIMEOUT 1; SKIP 92; of those that passed in the run before, `threadstatus-9333` and `unpack_sums_6` failed, which measure time | the same | 3 min |
| 2026-12-23 | haskell98 on ECL 21.2.1, with YHS-0.7 | 995 passed, 3 failed of 998, 1 skipped (`doc/plans/PORTABILITY.md`) | `make LISP=ecl test TESTFLAGS="-j 4 -t 300"`, haskell98 only, the library already in the unit cache | 14 min |

## The GHC testsuite

- `ref/ghc-testsuite` is made by the recipe in `ref/README.md`
  (ghc-9.14.1-release, 902339d).  The counts are for the runner's
  `DEFAULT_DIRS`, with GHC's own expected outputs.
- Run it as an ordinary user on a build that nothing else uses.
- No test that passed in the first run fails in the last one.
- **Flaky** (they differ between runs of the same build, by timing or load):
  conc016 (GHC's own comment says so), conc032, T1780, mask002, process009,
  throwto002 (two threads that kill each other without end), threadstatus-9333
  (expects `yield` to let another thread run; the build of 23 December, which
  passed it, fails on the machine of the 24th too),
  unpack_sums_6.
- SKIP reasons are the last column of `results.tsv`: a way of compiling that
  has no meaning here (`only_ways(...)`, 24), Cmm and other files that need
  GHC (`req_cmm`, `extra_files`, `-package ghc`), and a feature of GHC's
  runtime system.
