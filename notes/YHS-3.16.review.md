# Review: YHS-3.16 — Real programs that need no other packages

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-25
- **Commit reviewed:** `REVCOMMIT`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of the ticket's branch
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 1,086 passed, 0 failed.  haskell-1.2: 28 passed.  embed: 2 passed.  Ratchet: 0 raised.  shellcheck: clean.  liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

The programs, against their GHC 9.4.7 builds: a sample of 131 runs of alex, BNFC, lhs2TeX, language-c, pointfree and haskell-src-exts, Cabal's 67 files, and MicroHs on its 340 test programs give the same output, files and exit codes.  Messages on standard error differ in the program's name and in the line of source that an uncaught error shows here.

GHCCOUNT

ECLCOUNT

SPEEDCHECK

## Required changes
- Done: `Control.Monad` in Haskell 98 mode had exported `<$` as a method of Functor, which its Functor does not have.
- Done: the tests showed that `ioeGetErrorString` gave the description where base gives the kind.

## Roadmap amendments
None.
