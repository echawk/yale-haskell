# Review: YHS-3.16 — Real programs that need no other packages

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-25
- **Commit reviewed:** `44bb131`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of the ticket's branch
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 1,086 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 2 passed.  Ratchet: 0 raised.  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

The programs, against their GHC 9.4.7 builds: a sample of 131 runs of alex, BNFC, lhs2TeX, language-c, pointfree and haskell-src-exts, Cabal's 67 files, and MicroHs on its 340 test programs give the same output, files and exit codes.  Messages on standard error differ in the program's name and in the line of source that an uncaught error shows here.

`tools/conformance/ghc_testsuite.py`: 803 of 1,054 pass, from 794.  Ten newly pass; threadstatus-9333, which depends on timing, newly fails.

ECL 21.2.1: builds; the 26 new tests and those under `system/`, `parallel/` and `runtime-errors/` pass (77 of 77).  The first run showed `copyFile`, processes and letter case wrong there, and that the build passed over a file that did not compile; the earlier counts on ECL (995 of 998, YHS-0.7) were made with the runtime of the day before in one file.  The whole suite has not been run on ECL again.

`bench/run-bench`: queens, tree, sieve, ioloop, interp and wheel within 3% of the build before.  A program that imports Control.Monad.State starts in 0.40 s, from 1.02; Data.Text (0.25) and Data.Map (0.48) are as before.

## Required changes
- Done: `Control.Monad` in Haskell 98 mode had exported `<$` as a method of Functor, which its Functor does not have.
- Done: the tests showed that `ioeGetErrorString` gave the description where base gives the kind.

## Roadmap amendments
None.
