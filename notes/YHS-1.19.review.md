# YHS-1.19: review

Reviewer: Claude (the session that also wrote the ticket, so not an independent
reader).

- haskell98: 1,217 of 1,218 as root, where `system/directory` fails as always.
- `ghc_should_fail.py --right`, 22 directories: 2,533 of the 2,737 programs GHC accepts are
  accepted.  The run itself counted 2,529: T13025 and T13025a were refused and are fixed since,
  and T14441 and DeepSubsumption01 ran out of time while the library was being compiled; the
  four were tried again one by one.
- Real programs: 45 of 46 give GHC's output; `qcompute_size` of language-c differed before.
- GHC's test suite: 890 of 1,054 pass (884 with YHS-1.18), none that passed before
  fails.
- Compile time of four small programs, three times each, YHS-1.14 then this: 9.76 and 9.43 s,
  10.14 and 9.37 s.

Read: `constraint-evidence` and `cfam-find-in-class` must agree on what a class's evidence looks
like, and both ask `constraint-supers`, which looks only at the class.  An equality superclass
has no dictionary and is in neither.  A library compiled before this ticket has the old evidence
in its interface; the version stamp of the build makes the cache recompile it.
