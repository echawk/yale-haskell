# Ticket board

The live status of every ticket. Full specs are in [`roadmap.md`](roadmap.md) §8.

**Status values:** `todo` · `in-progress` · `review` · `changes-requested` · `done` · `blocked`

**Who edits what:**
- Builders change only their own ticket's row: `todo → in-progress → review`,
  or `blocked`.
- Reviewers set `changes-requested`, or approve. On approval the reviewer merges
  the branch into `ng` with `--no-ff` and sets `done`. Reviewers also update
  `GATE-N` rows.
- A ticket is **eligible** when its status is `todo` and every ticket it depends
  on is `done`. Builders take the lowest-numbered eligible ticket, following the
  roadmap's **Execution order** (0 → 1 → 2 → {3 ∥ 4} → 5 → 6 → 7).
- **Never push.** Ticket branches stay local. The human pushes `ng` to run CI.

**Parallel tracks:** after GATE-2, Track K (Milestone 3) and Track P (Milestone
4) are independent; run one builder per track.

**Setup notes:**
- These files already exist and tickets extend them, never recreate them:
  `AGENTS.md`, `CLAUDE.md`, `doc/harness/*`, `notes/`, `.claude/skills/*`,
  `README.md`, `.gitignore` and `.editorconfig`.
- Baseline (2026-11-12, SBCL 2.6.10):
  - `make test`: 925 passed, 0 failed.
  - Haskell 1.2: 20 passed.
  - `make embed-test`: 2 passed.
  - `make liquid-test`: hung in Z3 (YHS-0.2).
  - CI has been red for 40 runs (YHS-0.1).
- `tools/microcabal/MicroCabal` is a submodule pinned at 60337f9 and is not
  initialised in the setup checkout. YHS-0.5 handles it.
- The harness setup is one commit on branch `harness/setup`. The managing agent
  merges it into `ng`.

## Milestone 0 — Baseline and hygiene

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-0.1 | Fix CI | — | done | CI run 48252362817 on `d8f9098` (2026-12-09) is green on Ubuntu and macOS, 925 passed on each. Notes `notes/YHS-0.1.md`, `notes/YHS-0.1.review.md`. |
| YHS-0.1a | Linux CI failures after YHS-0.1 | YHS-0.1 | done | Merged into `ng`; `system/stack-overflow` fix unverified on Linux until the next CI run. See `notes/YHS-0.1a.review.md`. |
| YHS-0.1b | Linux SBCL stack-overflow exit status | YHS-0.1a | done | Merged into `ng`; focused review passed. End-to-end Ubuntu CI confirmation remains under YHS-0.1. See `notes/YHS-0.1b.review.md`. |
| YHS-0.2 | Z3 query timeout in yale-liquid | — | done | Branch `ticket/YHS-0.2-z3-timeout`; note `notes/YHS-0.2.md`. Hanging query: `tests/liquid/fq/pos/hex.ts.fq`. |
| YHS-0.3 | `scripts/check.sh` | YHS-0.1, YHS-0.2 | done | Merged into `ng`. See `notes/YHS-0.3.md`, `notes/YHS-0.3.review.md`. |
| YHS-0.4 | Ratchet counters | YHS-0.3 | done | Merged into `ng`. See `notes/YHS-0.4.md`, `notes/YHS-0.4.review.md`. Mallet and most `ocicl lint` counts are still open. |
| YHS-0.5 | Submodule in setup docs and tests | YHS-0.3 | done | Merged into `ng`. See `notes/YHS-0.5.md`, `notes/YHS-0.5.review.md`. |
| YHS-0.6 | Stale facts | — | done | Branch `ticket/YHS-0.6-stale-facts`; 139/140 extension probes; note `notes/YHS-0.6.md`. |
| YHS-0.7 | ECL and ABCL baselines | — | partial | ECL done: branch `ticket/YHS-0.7-ecl-baseline`; handoff `notes/YHS-0.7.md`. ABCL waits for a machine that has it. |
| YHS-0.7a | ECL `ffi-c-value` portability | — | done | Branch `ticket/YHS-0.7a-ecl-c-value`; handoff `notes/YHS-0.7a.md`. |
| YHS-0.7b | CCL host support | — | done | Branch `ticket/YHS-0.7b-ccl`; handoff `notes/YHS-0.7b.md`. |
| YHS-0.8 | Conformance baselines | YHS-0.6 | todo | `doc/harness/baselines.md` exists since YHS-3.1, with the test suite's and GHC testsuite's counts; the other runners are to be added. |
| YHS-0.9 | Hermetic build check | — | done | Merged into `ng` on 2026-12-01. The timeout that blocked it is fixed by YHS-0.9a. See `notes/YHS-0.9.review.md`. |
| YHS-0.9a | Large derived records compile in seconds | — | done | Merged into `ng`. See `notes/YHS-0.9a.md`, `notes/YHS-0.9a.review.md`. |
| YHS-0.9b | Parallel runs corrupt the unit cache | — | done | Merged into `ng`. See `notes/YHS-0.9b.md`, `notes/YHS-0.9b.review.md`. |
| GATE-0 | Milestone 0 gate | YHS-0.1–0.9 | todo | Needs the human's push of `ng` and green CI. |

## Milestone 1 — Correctness infrastructure

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-1.1 | Safe mode for program and library units | GATE-0 | done | Merged into `ng`. See `notes/YHS-1.1.md`, `notes/YHS-1.1.review.md`. Done before GATE-0 at the owner's request. |
| YHS-1.2 | Safe prelude image and full safe run | YHS-1.1 | done | Merged into `ng`. See `notes/YHS-1.2.md`, `notes/YHS-1.2.review.md`. No finding needed a ticket. |
| YHS-1.3 | Typed-core lint | GATE-0 | todo | Spike: can FLIC after optimize be retyped? |
| YHS-1.4 | Metamorphic runner | GATE-0 | done | Merged into `ng`. See `notes/YHS-1.4.md`, `notes/YHS-1.4.review.md`. Done before GATE-0 at the owner's request. Running it in `check.sh`: YHS-1.6. |
| YHS-1.5 | Coverage floor with sb-cover | GATE-0 | todo | Does sb-cover see mumble code? **verify** |
| YHS-1.6 | Wire correctness tools into check and CI | YHS-1.2, YHS-1.3, YHS-1.4, YHS-1.5 | todo | Updates the `correctness` skill. |
| YHS-1.7 | Lint of FLIC and GRIN after every pass | — | done | Added at the owner's request (2026-12-29: "more assurance"). See `notes/YHS-1.7.md`, `notes/YHS-1.7.review.md`. |
| YHS-1.8 | Why an instance cannot be derived | — | done | The message names the field, the missing instance and a remedy. See `notes/YHS-1.8.md`, `notes/YHS-1.8.review.md`. |
| YHS-1.9 | The parts of the compiler that no test reaches: a coverage tool, and tests of the messages | YHS-3.27 | done | Added after the baseline (2026-12-30). See `notes/YHS-1.9.md`, `notes/YHS-1.9.review.md`. |
| YHS-1.10 | Checks that a polymorphic argument, a hidden type and a local signature are what they say | YHS-1.9, YHS-6.14 | done | Programs that could take one type for another (2026-12-30). See `notes/YHS-1.10.md`, `notes/YHS-1.9.review.md`. |
| YHS-1.11 | The kinds of types: inferred for declarations, checked everywhere | YHS-1.10 | done | `doc/STRATEGY-CODE.md` 4's gap (2026-12-30). See `notes/YHS-1.11.md`, `notes/YHS-1.11.review.md`. |
| YHS-1.12 | What `coerce` and `deriving via` may not do | YHS-1.11 | done | Any type could be coerced to any other (2026-12-30). See `notes/YHS-1.12.md`, `notes/YHS-1.11.review.md`. |
| YHS-1.13 | Type family instances that disagree, newtypes that hide a type | YHS-1.12 | done | (2026-12-30) See `notes/YHS-1.13.md`, `notes/YHS-1.13.review.md`. |
| YHS-1.14 | Types that instances, matches and kinds decide; three extensions without the modern Prelude | YHS-1.13 | done | (2026-12-30) See `notes/YHS-1.14.md`, `notes/YHS-1.14.review.md`. |
| YHS-1.15 | Right programs that were refused: GHC's `should_compile` | YHS-1.14 | done | (2026-12-30) See `notes/YHS-1.15.md`, `notes/YHS-1.15.review.md`. |
| YHS-1.16 | An exception from another thread leaves nothing broken | YHS-1.15 | done | (2026-12-30) See `notes/YHS-1.16.md`, `notes/YHS-1.16.review.md`. |
| YHS-1.17 | Compiles that never ended; wrong uses of type families, instances and `TypeError` | YHS-1.16 | done | (2026-12-30) See `notes/YHS-1.17.md`, `notes/YHS-1.17.review.md`. |
| YHS-1.18 | Signatures with gaps (PartialTypeSignatures) | YHS-1.17 | done | (2026-12-30) See `notes/YHS-1.18.md`, `notes/YHS-1.18.review.md`. |
| YHS-1.19 | Constraints as types, and arithmetic in types | YHS-1.18 | done | (2026-12-30) See `notes/YHS-1.19.md`, `notes/YHS-1.19.review.md`. |
| YHS-1.20 | Small programs in library styles | YHS-1.19 | done | (2026-12-30) See `notes/YHS-1.20.md`, `notes/YHS-1.20.review.md`. |
| YHS-1.21 | Signatures that decide nothing | YHS-1.20 | done | (2026-12-30) See `notes/YHS-1.21.md`, `notes/YHS-1.21.review.md`. |
| YHS-1.22 | A class passed as an argument, matched on | YHS-1.21 | done | (2026-12-30) See `notes/YHS-1.22.md`, `notes/YHS-1.22.review.md`. |
| YHS-1.23 | More programs in library styles | YHS-1.22 | done | (2026-12-30) See `notes/YHS-1.23.md`, `notes/YHS-1.23.review.md`. |
| YHS-1.24 | Methods at type arguments; superclasses that may be the class | YHS-1.23 | done | (2026-12-30) See `notes/YHS-1.24.md`, `notes/YHS-1.24.review.md`. |
| YHS-1.25 | Run-time errors, small integers, readers, library edges | YHS-1.24 | done | (2026-12-30) See `notes/YHS-1.25.md`, `notes/YHS-1.25.review.md`. |
| YHS-1.26 | What every branch needs | YHS-1.25 | done | (2026-12-30) See `notes/YHS-1.26.md`, `notes/YHS-1.26.review.md`. |
| YHS-1.27 | `*` as a type, and quotes as written | YHS-1.26 | done | (2026-12-30) See `notes/YHS-1.27.md`, `notes/YHS-1.27.review.md`. |
| YHS-1.28 | Roles | YHS-1.27 | done | (2026-12-30) See `notes/YHS-1.28.md`, `notes/YHS-1.28.review.md`. |
| YHS-1.29 | A dictionary that is a value | YHS-1.28 | done | (2026-12-30) See `notes/YHS-1.29.md`, `notes/YHS-1.29.review.md`. |
| YHS-1.30 | withDict, and constraints on types without variables | YHS-1.29 | done | (2026-12-31) See `notes/YHS-1.30.md`, `notes/YHS-1.30.review.md`. |
| YHS-1.31 | Temporary directories left by another process | YHS-1.30 | done | (2026-12-31) See `notes/YHS-1.31.md`, `notes/YHS-1.31.review.md`. |
| YHS-1.32 | Library styles, fourth batch: Traversable of newtypes, families that use themselves, sums in constraints, cmpNat | YHS-1.31 | done | (2026-12-31) See `notes/YHS-1.32.md`, `notes/YHS-1.32.review.md`. |
| YHS-1.33 | Equalities of families in constructors' contexts | YHS-1.32 | done | (2027-01-02) See `notes/YHS-1.33.md`, `notes/YHS-1.33.review.md`. |
| YHS-1.34 | Library styles, fourth batch, second part | YHS-1.33 | done | (2027-01-02) See `notes/YHS-1.34.md`, `notes/YHS-1.34.review.md`. |
| YHS-1.35 | GHC's tests that still fail, a fourth time | YHS-1.34 | done | (2027-01-02) See `notes/YHS-1.35.md`, `notes/YHS-1.35.review.md`. |
| YHS-1.36 | The kinds of type variables in reify | YHS-1.35 | done | (2027-01-02) See `notes/YHS-1.36.md`, `notes/YHS-1.36.review.md`. |
| YHS-1.37 | Library styles, fifth batch, with fgl and atp-haskell | YHS-1.36 | done | (2027-01-02) See `notes/YHS-1.37.md`, `notes/YHS-1.37.review.md`. |
| YHS-1.38 | Programs around the faults of YHS-1.37 | YHS-1.37 | done | (2027-01-02) See `notes/YHS-1.38.md`, `notes/YHS-1.38.review.md`. |
| YHS-1.39 | regex-tdfa, Earley and Advent of Code; unboxed arrays | YHS-1.38 | done | (2027-01-02) See `notes/YHS-1.39.md`, `notes/YHS-1.39.review.md`. |
| YHS-1.40 | husk, c2hs and the Koka compiler; texts that share | YHS-1.39 | done | (2027-01-02) See `notes/YHS-1.40.md`, `notes/YHS-1.40.review.md`. |
| YHS-1.41 | Updates of large records as copies | YHS-1.40 | done | (2027-01-02) See `notes/YHS-1.41.md`, `notes/YHS-1.41.review.md`. |
| YHS-1.42 | Units compiled in several processes (`-j`) | YHS-1.41 | done | (2027-01-02) See `notes/YHS-1.42.md`, `notes/YHS-1.42.review.md`. |
| YHS-1.43 | The Elm compiler; binary, builders and small memory | YHS-1.42 | done | (2027-01-02) See `notes/YHS-1.43.md`, `notes/YHS-1.43.review.md`. |
| YHS-1.44 | An executable that holds the common library modules | YHS-1.43 | done | (2027-01-02) See `notes/YHS-1.44.md`, `notes/YHS-1.44.review.md`. |
| YHS-1.45 | Equalities in library modules, whatever was loaded before | YHS-1.44 | done | (2027-01-02) See `notes/YHS-1.45.md`, `notes/YHS-1.45.review.md`. |
| YHS-1.46 | ECL's build, and a warning of CI's linter | YHS-1.45 | done | (2027-01-02) See `notes/YHS-1.46.md`, `notes/YHS-1.46.review.md`. |
| YHS-3.28 | The Bluespec compiler; text encodings and newline modes on handles; Unicode character tests as GHC's | YHS-3.27 | done | See `notes/YHS-3.28.md`, `notes/YHS-1.9.review.md`. |
| GATE-1 | Milestone 1 gate | YHS-1.1–1.6 | todo | |

## Milestone 2 — Miscompilations (Agda faults and the fuzzer)

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-2.1 | Reproducible Agda build and Succeed run | GATE-1 | todo | Needs the submodule; set `CABALDIR` under `build/`. Long run. |
| YHS-2.2 | Agda faults under safe mode | YHS-2.1 | todo | |
| YHS-2.3 | Minimise and fix the first Agda miscompilation | YHS-2.2 | todo | Expected output from GHC. More faults become `2.3a` ... rows. |
| YHS-2.4 | Random program generator v1 | GATE-1 | done | Merged into `ng`. See `notes/YHS-2.4.md`, `notes/YHS-2.4.review.md`. Done before GATE-1 at the owner's request. |
| YHS-2.5 | Fuzz runner, oracle and reducer | YHS-2.4 | done | Merged into `ng`. See `notes/YHS-2.4.md`, `notes/YHS-2.4.review.md`. |
| YHS-2.5a | `gcd 0 0` was an error | — | done | Merged into `ng`. See `notes/YHS-2.4.md`, `notes/YHS-2.4.review.md`. Found by the fuzzer. |
| YHS-2.5b | Unused recursive local functions did not compile | — | done | Merged into `ng`. See `notes/YHS-2.4.md`, `notes/YHS-2.4.review.md`. Found by the fuzzer. |
| YHS-2.6 | Fuzzer in CI | YHS-2.5 | todo | |
| GATE-2 | Milestone 2 gate | YHS-2.1–2.6 | todo | |

## Milestone 3 — Conformance number and compile time (Track K)

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-3.1 | GHC-testsuite baseline and categories | GATE-2 | done | Merged into `ng`. See `notes/YHS-3.1.md`, `notes/YHS-3.1.review.md`. Done before GATE-2 at the owner's request, as are 3.2 to 3.4b. |
| YHS-3.2 | Triage failures | YHS-3.1 | done | `doc/plans/CONFORMANCE.md`, section of 2026-12-23. See `notes/YHS-3.1.md`. |
| YHS-3.3 | Missing primitive operations and base modules | YHS-3.2 | done | Merged into `ng`. See `notes/YHS-3.3.md`, `notes/YHS-3.3.review.md`. |
| YHS-3.4 | Syntax and deriving gaps | YHS-3.2 | done | Merged into `ng`. See `notes/YHS-3.3.md`, `notes/YHS-3.3.review.md`. |
| YHS-3.4a | Wrong results: strict fields, dictionary order, self-referring instances | YHS-3.2 | done | Merged into `ng`. See `notes/YHS-3.4a.md`, `notes/YHS-3.4a.review.md`. |
| YHS-3.4b | Runtime: asynchronous exceptions, runtime errors' types, floats, hPutStr | YHS-3.2 | done | Merged into `ng`. See `notes/YHS-3.4a.md`, `notes/YHS-3.4a.review.md`. |
| YHS-3.4c | `(Num a, Num b, a ~ b) =>` instances get wrong code (T2985); a literal pattern under an existential's class (gadt2) | YHS-3.2 | done | Merged into `ng`. See `notes/YHS-3.4c.md`, `notes/YHS-3.4c.review.md`. |
| YHS-3.4d | The compiler fails on T5759 and T4235 | YHS-3.2 | done | Merged into `ng`. See `notes/YHS-3.4c.md`, `notes/YHS-3.4c.review.md`. |
| YHS-3.5 | Fixpoint round counters | GATE-2 | todo | |
| YHS-3.6 | Compile-time benchmark | GATE-2 | done | Done before GATE-2 at the owner's request (2026-12-29); interfaces as data came with it. See `notes/YHS-3.6.md`, `notes/YHS-3.6.review.md`. |
| YHS-3.7 | HasCallStack with locations | YHS-3.2 | done | Merged into `ng`. See `notes/YHS-3.7.md`, `notes/YHS-3.7.review.md`. |
| YHS-3.8 | A type with one constructor of one lazy field is its field | — | done | Merged into `ng`. See `notes/YHS-3.8.md`, `notes/YHS-3.8.review.md`. |
| YHS-3.9 | Error messages: the source line, the cause, a suggestion | YHS-3.2 | done | Added at the owner's request (2026-12-23). Merged into `ng`. See `notes/YHS-3.7.md`, `notes/YHS-3.7.review.md`. |
| YHS-3.10 | Evaluation order: record patterns as written; Strict in `do`, `case` and guards | YHS-3.2 | done | Found by YHS-3.8's run. Merged into `ng`. See `notes/YHS-3.10.md`, `notes/YHS-3.10.review.md`. |
| YHS-3.11 | Template Haskell: quotes of newer declarations, local names, `reify` in full | YHS-3.2 | done | Added at the owner's request (2026-12-24). Merged into `ng`. See `notes/YHS-3.11.md`, `notes/YHS-3.11.review.md`. |
| YHS-3.12 | Records: updates of a duplicated field, HasField instances written by hand | YHS-3.2 | done | Added at the owner's request (2026-12-24). Merged into `ng`. See `notes/YHS-3.11.md`, `notes/YHS-3.11.review.md`. |
| YHS-3.13 | Types: constraint families over lists, impredicative types, arithmetic on type literals, classes without parameters | YHS-3.2 | done | Added at the owner's request (2026-12-24). Merged into `ng`. See `notes/YHS-3.11.md`, `notes/YHS-3.11.review.md`. |
| YHS-3.14 | Syntax: the rest of arrow notation, OverloadedLists patterns, RebindableSyntax `do`, ExtendedDefaultRules | YHS-3.2 | done | Added at the owner's request (2026-12-24). Merged into `ng`. See `notes/YHS-3.11.md`, `notes/YHS-3.11.review.md`. |
| YHS-3.15 | Types: matches on type equalities, constraints as types, associated type defaults, DeriveAnyClass's contexts, Type.Reflection's patterns | YHS-3.13 | done | Added at the owner's request (2026-12-24). Merged into `ng`. See `notes/YHS-3.15.md`, `notes/YHS-3.15.review.md`. |
| YHS-3.16 | Real programs that need no other packages: run against GHC's builds, and what stopped them fixed; the instances of base, containers and mtl that were missing | YHS-3.15 | done | Added at the owner's request (2026-12-24). Merged into `ng`. See `notes/YHS-3.16.md`, `notes/YHS-3.16.review.md`. |
| YHS-3.17 | GHC's tests: NamedDefaults across modules, `--main-is`, equalities from GADT matches, lazy ST, and smaller ones | YHS-3.16 | done | Added at the owner's request (2026-12-29). See `notes/YHS-3.17.md`, `notes/YHS-3.17.review.md`. |
| YHS-3.18 | A signature's constraint at the type a GADT match makes of its variable | YHS-3.17 | done | GHC's tcrun039. See `notes/YHS-3.18.md`, `notes/YHS-6.6.review.md`. |
| YHS-3.19 | ApplicativeDo's grouping of statements | YHS-3.18 | done | GHC's ado001, ado011, T13875. See `notes/YHS-3.19.md`, `notes/YHS-6.6.review.md`. |
| YHS-3.20 | Implicit parameters bound more than once in a definition | YHS-3.19 | done | GHC's tcrun023, T18627. See `notes/YHS-3.20.md`, `notes/YHS-6.6.review.md`. |
| YHS-3.21 | A new unboxed array holds zeros | YHS-3.20 | done | GHC's arr018; the dictionary of a one-method class may be a constant. See `notes/YHS-3.21.md`, `notes/YHS-6.6.review.md`. |
| YHS-3.22 | A stack overflow is an exception, and the stack has its guard pages | YHS-3.21 | done | GHC's conc012. See `notes/YHS-3.22.md`, `notes/YHS-6.6.review.md`. |
| YHS-3.23 | Typeable of applied variables; contexts at whole types in methods | YHS-3.22 | done | GHC's T25998. See `notes/YHS-3.23.md`. |
| YHS-3.24 | Type errors put off; a constraint family settled by a match; unboxed fields shown | YHS-3.23 | done | Eleven of GHC's test programs. See `notes/YHS-3.24.md`, `notes/YHS-1.8.review.md`. |
| YHS-3.25 | Template Haskell's look at the module's own fields and methods | YHS-3.24 | done | Splices run in the text's order; `deriving .. via` a type of several words. See `notes/YHS-3.25.md`, `notes/YHS-1.8.review.md`. |
| YHS-3.26 | Odds and ends that GHC's test programs show: derived instances of existential constructors, views in or-patterns, superclasses at applied types | YHS-6.12 | done | A superclass's dictionary passed twice was a crash. See `notes/YHS-3.26.md`, `notes/YHS-1.8.review.md`. |
| YHS-3.27 | Odds and ends (a command's signature, SomeChar), and two of GHC's own tools | YHS-3.26 | done | See `notes/YHS-3.27.md`, `notes/YHS-1.9.review.md`. |
| GATE-3 | Milestone 3 gate | YHS-3.1–3.6 | todo | |

## Milestone 4 — Pandoc chain I: basement, memory, crypton (Track P)

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-4.1 | basement builds | GATE-2 | todo | Fix name resolution, not a patch, unless justified. |
| YHS-4.2 | memory builds | YHS-4.1 | todo | |
| YHS-4.3 | crypton survey | YHS-4.2 | todo | Report only; refines 4.4 and 4.5. |
| YHS-4.4 | crypton builds | YHS-4.3 | todo | |
| YHS-4.5 | tls and http-client-tls build | YHS-4.4 | todo | No real network connections in tests. |
| GATE-4 | Milestone 4 gate | YHS-4.1–4.5 | todo | |

## Milestone 5 — Pandoc chain II and user programs

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-5.1 | Pandoc closure status | GATE-4 | todo | Report only. |
| YHS-5.2 | Template Haskell packages | YHS-5.1 | todo | Through `src/compiler/th/` (north-star hook). |
| YHS-5.3 | C-library packages | YHS-5.1 | todo | |
| YHS-5.4 | commonmark and texmath | YHS-5.1 | todo | |
| YHS-5.5 | User-program batch harness | GATE-3 | todo | Corpus licensing is an open decision. Provenance file required. |
| YHS-5.6 | Fix top user-program failure causes | YHS-5.5 | todo | |
| GATE-5 | Milestone 5 gate | YHS-5.1–5.6 | todo | |

## Milestone 6 — Runtime performance I

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-6.1 | Performance baseline, over nofib too, and the worst of what it showed | GATE-5 | done | Done before GATE-5 at the owner's request (2026-12-29). See `notes/YHS-6.1.md`, `notes/YHS-6.1.review.md`. |
| YHS-6.2 | One-object thunks | YHS-6.1 | todo | Metamorphic and fuzz evidence required; may split into `6.2a`/`6.2b`. |
| YHS-6.3 | Demand analysis: absence | YHS-6.1 | todo | Metamorphic and fuzz evidence required. |
| YHS-6.4 | Demand analysis: strict constructor fields | YHS-6.3 | todo | Metamorphic and fuzz evidence required. |
| YHS-6.5 | Full laziness | YHS-6.1 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.5.md`, `notes/YHS-6.5.review.md`. |
| YHS-6.6 | A module's own functions that are used once, or not at all | YHS-6.5 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.6.md`, `notes/YHS-6.6.review.md`. |
| YHS-6.7 | Data.Word and Data.Int in machine words | YHS-6.6 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.7.md`, `notes/YHS-6.6.review.md`. |
| YHS-6.8 | Code written for any monad: superclasses' methods, arities of functions that call each other, derived newtypes' methods | YHS-6.7 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.8.md`, `notes/YHS-6.6.review.md`. |
| YHS-6.9 | gcd by the host, for exact fractions | YHS-6.8 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.9.md`, `notes/YHS-6.6.review.md`. |
| YHS-6.10 | The list monad's steps merged, and Double's methods by the host | YHS-6.9 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.10.md`, `notes/YHS-6.6.review.md`. |
| YHS-6.11 | Numbers and tuples shown by ordinary code; Word to Double; small safe expressions computed at once | YHS-6.10 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.11.md`, `notes/YHS-1.8.review.md`. |
| YHS-6.12 | Small functions inlined more; a recursive let's strict values in the order they need each other | YHS-6.11, YHS-3.25 | done | Added after the baseline (2026-12-29). See `notes/YHS-6.12.md`, `notes/YHS-1.8.review.md`. |
| YHS-6.13 | Values bound where they are used (float-in), and tests whose answer is known | YHS-6.12 | done | Added after the baseline (2026-12-30). See `notes/YHS-6.13.md`, `notes/YHS-1.9.review.md`. |
| YHS-6.14 | compare looks at each part once; `>=` of large tuples | YHS-6.13, YHS-3.28 | done | Found by the Bluespec compiler (2026-12-30). See `notes/YHS-6.14.md`, `notes/YHS-1.9.review.md`. |
| GATE-6 | Milestone 6 gate | YHS-6.1–6.4 | todo | |

## Milestone 7 — Runtime performance II

| ID | Title | Depends on | Status | Branch / notes |
|---|---|---|---|---|
| YHS-7.1 | CPR and worker/wrapper with `values` | GATE-6 | todo | Metamorphic and fuzz evidence required. |
| YHS-7.2 | Case-of-case with join points | GATE-6 | todo | Metamorphic and fuzz evidence required. |
| YHS-7.3 | Performance write-up | YHS-7.1, YHS-7.2 | todo | |
| GATE-7 | Milestone 7 gate | YHS-7.1–7.3 | todo | |
