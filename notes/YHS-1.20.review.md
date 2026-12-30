# YHS-1.20: review

Reviewer: Claude (the session that also wrote the ticket, so not an independent
reader).

- haskell98: 1,228 of 1,229 as root, where `system/directory` fails as always.
- `ghc_should_fail.py --right`, 22 directories: 2,535 of the 2,737 programs GHC accepts are
  accepted (2,533 with YHS-1.19); T11562 and T22491 are the new ones.  The run itself counted
  2,534: DeepSubsumption01 ran out of time while the library was being compiled, and passes alone.
- Real programs: 45 of 46 give GHC's output; `qcompute_size` of language-c differed before.
- GHC's test suite: 892 of 1,054 pass (890 with YHS-1.19).  `threadstatus-9333` passed then and
  failed now: it needs the new thread to run within one `yield`, and on a loaded machine it fails
  with the compiler of YHS-1.19 as well (17 of 18 tries, and one that passed).
- Compile time of four small programs, three times each, YHS-1.19 then this: 9.4 s, 8.8 s.

Read: the names that are no longer the Prelude's are found by `core-name-needs-import?`, a list of
names.  A name missing from it is accepted without an import, as before; a name wrongly on it would
refuse right programs, and the 2,737 programs of GHC show none.
