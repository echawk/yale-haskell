# YHS-3.16 — Real programs that need no other packages

- **Status:** done
- **Branch:** ticket/YHS-3.16-real-programs
- **Builder:** Claude
- **Date:** 2026-12-25

The owner asked for real Haskell programs after YHS-3.15.  Forty programs were fetched from GitHub; the ten that need nothing beyond the packages GHC ships were built with GHC 9.4.7 and run by both on their own examples.  Whatever stopped one was fixed, and then its whole class where that could be listed: the exports and the instances of GHC's own packages were compared with this library's by a script.  The table is in doc/plans/REAL-WORLD-TARGETS.md.  No program's source is in this repository.

## What changed

**Compiler**
- `type/scoped-tyvars.mumble`, `type/type-decl.mumble`: a local signature whose context is on the enclosing signature's variable (`go, go' :: C a => a -> a` where `a` is scoped) is part of a recursive group again; its context is the enclosing one's to give (Cabal's version parser).
- `tdecl/instance.mumble`: an instance's dictionary takes its parameters in the order of the head's variables also when a multi-parameter constraint comes first.  Wrong code before (Cabal's `Parsec (List sep b a)`).
- `type/unify.mumble`: the constraints on a variable that becomes an undecided family application are kept, and given to the variable the application reduces to, so that it can be defaulted: `Set.fromList [1, 2]` under OverloadedLists.
- `type/dictionary.mumble`: a missing instance for a constraint used as a type is an error with its place, not a failure of the compiler.
- `csys/dump-cse.mumble`: a type variable that nothing decided, in an exported monomorphic binding, no longer makes the compiler loop (alex's lexers).
- `csys/dump-interface.mumble`: an instance for every type (`C a`, `C (f a)`) is still one when its unit is read from the cache.
- `csys/compiler-driver.mumble`: a file found under two names (`src/A.hs` and `/home/u/p/src/A.hs`) is one unit.
- `derived/data.mumble`: derived Data has `Data a` for every parameter, used or not.
- `import-export/`: every wrong name of the import lists is reported, with its place.
- `parser/cpp.mumble`: CR LF line ends.
- Splices: a list of characters is a String literal, as in GHC, whatever OverloadedLists and OverloadedStrings say.

**Runtime**
- Each handle has its own locks.  One lock served all, so a thread that waited in a read stopped every other thread's output, and a program running several processes could hang (GHC's process/T1780, a third of the time on a busy machine).
- `readProcess` and its kin under `timeout`: the exception ends the process, as in GHC, instead of being reported as a program that does not exist or waited out (process/T8343).

**ECL**
- A file that ECL could not compile was passed over and its last good output loaded, so two builds ran with old code: `runtime-utils.mumble` since YHS-0.7 (a quoted keyword in the memory fence) and `base-runtime.lisp` in this ticket.  Both compile now, and a file that does not is an error.
- `copyFile`, a program that does not exist, words outside ASCII in a command, and the case of a few letters (title-case digraphs, Georgian) as on SBCL.

**Library**
- About 610 instances of base, containers, mtl, transformers, deepseq and template-haskell, and 54 modules.  `ControlDeepSeqBase` and `DataDataBase` hold the classes NFData and Data without the instances that need half of the library, so that importing Control.Monad.State does not load it.
- Lazy ByteString and lazy Text are lists of strict chunks (`tools/gen/lazy-chunked.py`, which replaces `lazy-bytestring.py`).
- Case conversion of Text by Unicode's SpecialCasing and CaseFolding (`src/base/text-case.lisp`).
- `Text.Printf` rewritten after base's.
- `Numeric`: a tie goes to the even digit, and `showEFloat (Just 0)` gives one digit, as GHC's base and unlike the Report.  Four expectations that were not GHC's are corrected (`bytestring-builder-isstring`, `survey-library-4`, `numeric-misc`, `io-handles`).
- Modules no longer export names that GHC's do not have where these could clash with a program's: `catch` from System.IO.Error, the readers and writers from Data.Binary, the rest of Data.List from GHC.List, MVars from GHC.Conc, `unsafeRead` and the like from Data.Array.ST and IO, all of Data.Typeable from Data.Dynamic.  Found by comparing every module's exports with GHC 9.4.7's; what is left are names of newer versions, and primitives in GHC.Base.
- `ioeGetErrorString` is the kind's text for all but user errors, as base's.
- Errors of files that cannot be opened say `does not exist (No such file or directory)`, `inappropriate type (is a directory)`; `copyFile`'s is an IOError.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | The programs give GHC's output | yes | the table in doc/plans/REAL-WORLD-TARGETS.md |
| 2 | Each fault fixed has a test whose output is GHC's | yes | the new tests under `lib/`, `language/`, `modules/`, `errors/`, `system/`, `th/`; outputs from GHC 9.4.7 (the errors' text is this compiler's) |
| 3 | Nothing that passed fails | yes | see the review |

## Known gaps / follow-ups
- 135 of the 3,988 instances compared are still missing: Generic for tuples of more than seven, `Op`'s numeric ones, ErrorT's and ListT's MonadCatch, POSIX record types, `Data (ViewL a)`.
- An IOError names this library's function (`openFile`) where GHC's names its own inner one (`withFile`).
- Programs that list other packages have not been tried (the end of the table's section).

## Questions for the reviewer
None.
