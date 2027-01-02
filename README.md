# Yale Haskell

Yale Haskell is a Haskell compiler written at Yale in the early 1990s by
the Yale Haskell Group.  Its last release, Y2.0.5 (1994), implemented
**Haskell 1.2**; this is its revival on a modern Common Lisp, version
**3.1.0.0**, which compiles Haskell 98 and Haskell 2010 with a large set
of GHC extensions and the commonly used libraries (CHANGELOG.md lists
the versions; doc/REVIVAL-PLAN.md the history).  Hackage packages build
with MicroCabal's Yale backend (doc/PACKAGES.md): about 80, the
dependencies of Agda among them, and Agda itself is the current target
(doc/plans/MICROCABAL.md).

The compiler is written in [*mumble*](src/mumble/README.md), a small
Scheme-flavoured Lisp dialect implemented on top of Common Lisp; despite
appearances it is **not** Scheme.
Haskell programs are compiled to Lisp and then to native code by the
host Lisp compiler.

## Building

You need [SBCL](https://www.sbcl.org) (tested with 2.6), `make`, and
[ocicl](https://github.com/ocicl/ocicl) for the Lisp libraries the
command line uses (clingon; cl-unicode for upcoming Unicode support),
pinned in `ocicl.csv`.

```sh
git submodule update --init   # MicroCabal, for Hackage packages (tools/microcabal/mcabal)
make deps       # ocicl install: fetch the Lisp libraries into ocicl/
make            # compiler, Haskell 98 prelude, build/sbcl/haskell98/yale-haskell
make haskell-1.2  # also the Haskell 1.2 system (only for --haskell1.2)
make test       # run the test suite
make SAFE=1 test  # the same with type checks in all compiled code
scripts/check.sh  # every check CI runs: shellcheck, both dialects, embed, liquid
make clean      # remove build/
```

Build logs are written to `build/sbcl/logs/`.

## Running

```sh
bin/yale-haskell prog.hs a b        # compile prog.hs, run Main.main; a b are getArgs
bin/yale-haskell                    # the interactive system
bin/yale-haskell repl prog.hs       # ... with prog.hs loaded
bin/yale-haskell -e 'sum [1..100]'  # evaluate and exit
bin/yale-haskell --help             # options: --backend, --printers, ...
bin/yale-haskell compile prog.hs --emit lisp -o prog.lisp   # compile only
bin/yale-haskell --haskell1.2 examples/demo/queens.hs       # Haskell 1.2 (make haskell-1.2)
```

`--ghc2021` and `--ghc2024` compile in GHC's languages of those names:
their extensions are on in every module, with GHC base's Prelude
(`--modern-prelude`); `-X NAME` (or `-XNAME`) turns on one more
extension, `-X NoNAME` turns one off, as for GHC.  A
`{-# LANGUAGE GHC2021 #-}` pragma, or a package's `default-language`,
does the same for one module.

Files with `{-# LANGUAGE CPP #-}` go through a built-in C preprocessor
(`#include`, `#define`, `#if`); `--cpp` applies it to every file, and
`-D NAME[=VALUE]` and `-I DIR` work as for cpp.

`build FILE [-o EXE]` makes a standalone executable, as `ghc FILE`
does: the image with the program compiled and loaded, which runs
`Main.main` with every argument its own (`--help` included) and needs
neither the source tree nor the environment.  Executables are large
(about 65 MB: the whole Lisp image) and start in about 0.05 s.

```sh
bin/yale-haskell build prog.hs -o prog && ./prog a b
```

`compile FILE --emit STAGES` writes compiler stages for the program's own
modules instead of running it, to `-o FILE` or stdout.  STAGES is a
comma-separated list:
- the passes `scope`, `depend`, `cfn`, `flic`, `optimize`,
  `strictness`, `grin` and `codegen`, as `--printers` shows them;
- `lisp`, the whole generated Lisp file;
- `asm`, SBCL's disassembly of each top-level function.

To see what the optimizations do, combine it with `--optimizers` (FLIC:
`foldr,inline,constant,lisp,arity,float,float-in,once`), `--grin-optimizations` (`-g`) and
`--backend`. Each list takes names, `+name`, `-name`, `all` or `none`.

The interactive system works like GHCi: type an expression to evaluate
it (an `IO` action is run), a definition (`x = ...`, `f x = ...`,
`data ...`, `let ...`) to keep it, or `import M`; commands include
`:type`, `:load`, `:reload`, `:browse`, `:info`, `:module`, `:set +t`,
`:set +s`, `:{ ... :}` and `:quit`, plus Yale Haskell's own `:grin`,
`:lisp`, `:flic` and `:asm` (show an expression's intermediate or generated
code), `:set backend`, `:set printers` and `:profile`.  `:?` lists
them.  With `rlwrap` installed it has line editing and history.  The
full guide, including current limitations, is [doc/REPL.md](doc/REPL.md).

Compiled modules are cached in `~/.cache/yale-haskell/` (or
`$YALE_HASKELL_CACHE_DIR`), so a program compiles once and later runs
reuse it until its sources change; the interactive system caches only
library modules and installed packages'.  `YALE_HASKELL_CACHE=0` turns the cache off and
`YALE_HASKELL_CACHE=library` limits it to library modules.  A new build
starts a new cache and removes those of the same checkout's older
builds.  See
`src/compiler/csys/unit-cache.mumble`.

Generated code is compiled without type checks (Lisp's `safety 0`), so a
compiler bug or a wrong `unsafeCoerce` can be a memory fault or a wrong
answer.  `YALE_HASKELL_SAFETY=3` (or `1`, cheaper checks) compiles the
program and the library modules it imports with checks instead: such a
value is then an error that names it (`The value 42 is not of type
LIST`).  It is for finding bugs: programs compile and run slower.  Safe
and unchecked modules are cached apart.  The Prelude in the executable
stays unchecked; `make SAFE=1` builds a second compiler,
`build/sbcl-safe/haskell98/yale-haskell`, whose Prelude and runtime are
checked too, and `make SAFE=1 test` runs the test suite with it.

Modules are looked for next to the importing file, then in the `-i DIR`
directories (and `$YALE_HASKELL_PATH`, colon-separated), then in
installed packages: `--package-db DIR` (or `$YALE_HASKELL_PACKAGE_DB`)
names a directory of packages, each `NAME-VERSION/` with its modules in
`src/`, its include files in `include/`, and a `yale-package` file of
`name:`, `version:`, `extensions:`, `cpp-options:` and `include-dirs:`
lines that apply to its own modules (MicroCabal's Yale backend,
`tools/microcabal/`, writes them).

`--main-is NAME` (GHC's `-main-is`) runs something other than `Main.main`:
a function of Main (`--main-is test`), another module's `main`
(`--main-is Tool`), or both (`--main-is Tool.run`).

Programs run with a 512 MB control stack, used only as far as they
recurse; `YALE_HASKELL_STACK_MB` sets another size.  A program that
runs out of stack prints `stack overflow` and exits with status 2, as
GHC's does.

Without a language flag the compiler reads Haskell 98 (and 2010);
`--modern-prelude` (implied by `--ghc2021` and `--ghc2024`) gives
modules GHC base's Prelude.  `--haskell98` is accepted and changes
nothing.  `--haskell1.2` selects the original system's Haskell 1.2,
where `main` is a `Dialogue`, e.g.

```haskell
main = appendChan stdout "Hello, world!\n" abort done
```

Its executable is built only by `make haskell-1.2`.

[doc/GUIDE.md](doc/GUIDE.md) is the guide to using Yale Haskell in
place of GHC and cabal (and from Common Lisp); Hackage packages are in
[doc/PACKAGES.md](doc/PACKAGES.md), Haskell inside Lisp files
(`#@hs{ ... }#`) in [doc/EMBEDDING.md](doc/EMBEDDING.md).

## What to expect

Performance and size figures below were measured on an Apple M4 with SBCL
2.6.9 and GHC 9.14.1 on 2026-10-31. Conformance and package counts carry
their own dates.

**Language.**  Haskell 98 and 2010, and GHC2021/GHC2024 with most of
GHC's extensions (139 of 140 extension probes on 2026-11-27;
doc/plans/GHC-EXTENSIONS.md).  Not there: quasi-quotes and parts of
Template Haskell, unboxed types (`Int#` is `Int`), and a 64-bit `Int`:
`Int` is SBCL's 63-bit fixnum.

**Libraries.**  base, containers, text, bytestring, mtl, transformers,
stm, parsec, time, process, directory, QuickCheck and the other common
boot-style libraries are built in; about 160 Hackage packages as of
2026-11-02 (aeson,
vector, optparse-applicative, megaparsec, prettyprinter ..., the
dependencies of Agda) build from source with MicroCabal.

**Speed of the compiled code.**  `bench/compare-ghc` runs 17 programs
(nofib-style and library-heavy ones) with Yale Haskell and GHC.  Yale
Haskell's CPU time is 0.1x to 3x GHC -O2's, 1.4x at the geometric mean
(except statemonad, mostly garbage collection, which varied from 1.8x
to 5.6x between runs), and below GHC -O0's on 13 of the 17; it
allocates about as much (1.1x at the geometric mean of the 14 that
allocate).  Over 93 programs of GHC's own nofib suite it is 3.0x GHC -O2's,
as fast as GHC -O0's (2026-12-29, Linux x86-64; `bench/compare-nofib`).

| program | Yale (s) | GHC -O2 (s) | ratio | Yale MB | GHC MB |
|---|---|---|---|---|---|
| integrate (Double loops) | 0.014 | 0.096 | 0.1x | 51 | 116 |
| wheel (lazy streams) | 0.005 | 0.009 | 0.6x | 10 | 11 |
| queens (lists) | 0.116 | 0.142 | 0.8x | 124 | 116 |
| loop (strict Int loop) | 0.179 | 0.190 | 0.9x | 0 | 0 |
| tree (data, pattern matching) | 0.189 | 0.183 | 1.0x | 580 | 446 |
| foldable (derived Traversable) | 0.313 | 0.206 | 1.5x | 1122 | 780 |
| ioloop (file I/O, read) | 0.179 | 0.109 | 1.6x | 658 | 1272 |
| mapcount (Data.Map, IntMap) | 0.472 | 0.273 | 1.7x | 1967 | 794 |
| nfib (calls, Int arithmetic) | 0.503 | 0.259 | 1.9x | 0 | 0 |
| textproc (Data.Text) | 0.189 | 0.093 | 2.0x | 494 | 697 |
| bigint (Integer) | 0.108 | 0.053 | 2.0x | 559 | 556 |
| starray (STUArray sieve) | 0.135 | 0.047 | 2.9x | 1 | 1 |

The rest, and the history of each optimization, are in
bench/RESULTS.md.  Where Yale Haskell is slower it is mostly in
dictionary-passing code inside recursive overloaded functions
(doc/plans/SPECIALIZE.md) and in garbage collection.

**Compilation.**  `yale-haskell prog.hs` compiles what changed and runs
it: a 40-line program compiles in under 0.1 s, and a program whose
compiled units are cached starts in 0.03 s.  Libraries are compiled
once per build of Yale Haskell and cached (`~/.cache/yale-haskell`).
`make` compiles the common ones ahead, in about 20 s (four processors;
`-j N` says how many modules are compiled at once, src/cli/jobs.lisp),
and puts them into a second executable of 185 MB, in which programs run
by themselves: one that uses State, Map and Text starts in 0.1 s, where
loading those modules took 0.5.  `make WARM=no` leaves both out.  (aeson and its
dependencies took three minutes before December 2026; not timed since.)
This is slower than GHC for large code bases.

**Executables.**  `yale-haskell build` makes a 68 MB executable (the
whole Lisp image) that starts in 0.02 s, with 87 MB resident for hello
world.

**Lisp.**  The compiler and the compiled program are Common Lisp in one
image: Lisp functions are Haskell primitives (interface files), and a
Lisp program can load the compiler with ASDF and contain Haskell
(doc/EMBEDDING.md).

## Layout

| Path | Contents |
|---|---|
| `src/mumble/` | the mumble dialect (Common Lisp implementation) and its compilation-unit system — [what is mumble?](src/mumble/README.md) |
| `src/compiler/` | the compiler phases (`parser/`, `type/`, `backend/`, …), the interactive top level (`command-interface/`), and `system.mumble`, which loads them all |
| `src/runtime/` | runtime primitives used by compiled Haskell code |
| `src/base/` | the Lisp runtime of the Haskell 98 libraries (text, bytestring, I/O, POSIX, parallelism) |
| `src/ffi/` | the C foreign function interface (doc/FFI.md) |
| `src/cli/` | the command line (`bin/yale-haskell`) |
| `src/liquid/` | refinement types (doc/plans/LIQUID-HASKELL.md) |
| `lib/haskell-1.2/` | the Haskell 1.2 Prelude and libraries |
| `lib/haskell98/` | the Haskell 98 and 2010 Prelude and libraries, and base, containers, text, mtl ... under their GHC module names |
| `examples/` | the tutorial and demo programs (Haskell 1.2) |
| `tools/build/` | Lisp drivers used by the Makefile |
| `tools/microcabal/` | MicroCabal's Yale backend and the package patches (doc/PACKAGES.md) |
| `tools/conformance/` | conformance runners: extension probes, nofib, real programs |
| `tools/emacs/` | the original Emacs interface |
| `tests/` | test suite (`make test`) |
| `doc/` | documentation; [doc/REVIVAL-PLAN.md](doc/REVIVAL-PLAN.md) is the modernisation history, [doc/plans/](doc/plans/README.md) the current plans, `doc/history/` the 1994 README |
| `bench/` | benchmarks against GHC ([bench/RESULTS.md](bench/RESULTS.md)) |
| `ref/` | untracked reference clones (Hugs, the H98 Report); `make ref` |
| `build/` | all build output |

## License

See [Copyright](Copyright): free to copy and use with attribution to the
Yale University Computer Science Department.

## Project plan and agent workflow

Development is planned as small tickets that builder agents implement and
reviewer agents verify through milestone gates:

- [AGENTS.md](AGENTS.md): rules for every coding agent (Claude Code reads it
  through [CLAUDE.md](CLAUDE.md));
- [doc/harness/roadmap.md](doc/harness/roadmap.md): the plan of record
  (milestones, tickets, correctness strategy, north star);
- [doc/harness/TICKETS.md](doc/harness/TICKETS.md): the ticket board;
- [doc/harness/agent-protocol.md](doc/harness/agent-protocol.md): the ticket
  lifecycle, review checklist and gates;
- `notes/`: handoff, review and gate notes, with evidence;
- `.claude/skills/`: the workflow skills (`start-ticket`, `finish-ticket`,
  `review-ticket`, `milestone-gate`) and domain skills (`yale-dev`,
  `correctness`, `perf-change`, `conformance-target`).

In Claude Code, say "start the next ticket" (builder), "review YHS-0.1"
(reviewer) or "run gate 0".
