# Plan: Lisps other than SBCL

Mumble is about 2,700 lines of CL macros and packages
(src/mumble/cl-*.lisp); the compiler is ordinary code on top.  Porting
is mostly a matter of finding the SBCL-specific bits.

## ECL baseline of 2026-12-23 (YHS-0.7)

ECL 21.2.1 (Ubuntu's package) on Linux x86-64, 4 cores, with the changes
below; 995 of the 998 haskell98 tests that run there pass (942 before the last
round of fixes).  Without the changes the image built and ran simple
programs, but a caught exception, an MVar, a thread or a primitive operation
of GHC.Exts was an undefined function: the runtime files that define them
were loaded on SBCL only.

What was SBCL-only and now has a portable form beside SBCL's own:

| What | Where | SBCL | Elsewhere |
|---|---|---|---|
| Raw memory, compare-and-swap, barriers, finalizers, mutexes | `src/base/host-runtime.lisp` (package YALE-HOST) | SBCL's own symbols, so the same code as before | CFFI, Bordeaux Threads, trivial-garbage; ECL's own compare-and-swap |
| POSIX calls: files, directories, descriptors, pipes, signals, clocks | `src/base/host-posix.lisp` | sb-posix | the same functions over CFFI, for Linux (x86-64, arm64) and macOS |
| Int arithmetic that wraps | `wrapping-op`, `cl-definitions.lisp` | modular arithmetic | C arithmetic on ECL; otherwise a test and a wrap |
| UTF-8 conversion, binary handles | `base-runtime.lisp`, `text-runtime.lisp`, `handle-prims.mumble` | SBCL's external formats | Babel; ECL's external formats |
| Haskell threads | `concurrent-runtime.lisp` | Bordeaux Threads, condition variables | the same; on ECL its own threads, and one that waits looks again every millisecond (21.2.1 lost wakeups to interrupted threads, and an exception could find a lock of Bordeaux Threads' own held) |
| Memory allocated for C | `ffi-runtime.lisp` | `malloc` | `malloc` too (CFFI's allocator on ECL is another one, and `free` of its memory crashed) |
| A program's own modules | `load-code-in-core` | compiled as a file | compiled as a file on ECL too: its bytecodes keep a stack frame for a tail call |

Also: a unit's interface is compiled by ECL without C optimization
(`call-compiling-data`): the Prelude's took gcc 2 minutes 20 seconds at -O2,
and more than 13 GB at -O1; it takes 10 seconds and little memory now.  The C stack is 1 GB
(`$YALE_HASKELL_STACK_MB`), where dash's `ulimit` had left it at 8 MB.  The
libraries' compiled files are in `build/ecl/asdf-cache`, not in the home
directory of whoever ran it first.

What still depends on SBCL:

- **Standalone executables** (`yale-haskell build`): SBCL saves its image.
  On ECL ASDF's `program-op` could link one.
- **Tail calls of unknown functions.**  A call of a known function in tail
  position is a jump on ECL too, but one through a function value takes
  stack, so `length` of 20 million elements overflows 1 GB
  (`prelude/length-long`).
- **The width of Int:** 63 bits on SBCL, 62 on ECL (each Lisp's fixnums).
  `language/show-integral` and `lib/intmap-negative` print it.
- **File names with `*`, `?` or `[`**, which `cl:pathname` takes for
  patterns; SBCL has `parse-native-namestring`.
- **Checks of the generated code** by the Lisp compiler's warnings, Lisp
  backtraces (`YALE_HASKELL_DEBUG`), `:profile`, the heap census and the
  garbage collector's settings.
- **Compile time.**  ECL compiles through C.  A first run compiles the library
  modules it imports: 80 seconds for `Control.Exception`, 10 minutes for
  `Language.Haskell.TH`.  Later runs start in 1.4 seconds, and a small program
  compiles in 1 to 2 seconds more.
  The slowest test program, `language/derived-read-large-record`, takes 45
  seconds, as on SBCL.

The three that fail are `language/show-integral`, `lib/intmap-negative` and
`prelude/length-long`, for the causes above; the standalone executables'
test is skipped.  To repeat it:

    make LISP=ecl
    make LISP=ecl test TESTFLAGS="-j 4 -t 300"

Without a filled unit cache many tests time out: run a program that imports
the module once first.  ABCL was not run (it is not installed on the test
machine), and CCL was not run again.

## ECL check of 2026-10-16 (partial)

The ECL build had been broken since 59a1ecb (System.Posix): its
`src/base/posix-runtime.lisp` names `sb-posix:` symbols the reader
cannot read elsewhere.  It now defines a stand-in SB-POSIX package
exporting those names on other Lisps (their bodies never run there).
Two more fixes for ECL: `tools/build/start.lisp` turns `*load-verbose*`
off before running the program (a cached unit's load printed `;;;
Loading ...` on standard output, failing 165 tests), and batch mode
handles storage conditions only on SBCL (ECL's stack overflow is one it
recovers from by growing the stack).

The last full ECL run, before the storage-condition fix: 253 of 283.  Of
its 30 failures, deep-recursion, tail-calls, length-long,
sum-product-double and cputime pass after the fix (checked one by one;
the full rerun was stopped, as it took the machine's CPUs).  Still
failing on ECL:
- SBCL-only by design: ffi/callbacks, ffi/callback-types (CFFI
  callbacks), language/int-wrap and from-integral-wrap
  (`mask-signed-field`), system/process, system/stack-overflow
  (segfaults, exit 139, instead of reporting);
- timeouts at 120 s (ECL compiles slowly): ffi/foreign-2010,
  ffi/marshalling, language/arrows, rank-n, specialize, lib/base-refs,
  containers, data-graph, intmap-negative;
- not yet looked at: show-integral, arith-exception, base-fold,
  base-mods, data-bytestring, hashmap, scientific, repl/session,
  pattern-signatures, system/directory (exit 1; its fixed /tmp
  directory also collides with a concurrent SBCL run).

## Status (2026-10-09)

| Lisp | Builds | Tests | Startup |
|------|--------|-------|---------|
| SBCL | yes (saved image) | 200 / 200 | instant |
| ECL 26.5 | yes (launcher script) | 193 / 200 | ~0.7 s |
| ABCL 1.9.2 | yes (launcher script) | 162 / 200 | ~20 s |

    make LISP=ecl            # or LISP=abcl; builds build/<lisp>/<dialect>/
    YALE_HASKELL_LISP=ecl bin/yale-haskell --haskell98 prog.hs
    YALE_HASKELL_LISP=ecl tests/run-tests -j 8

### How the build works

- **`tools/build/runtime.lisp`** loads everything the executable holds:
  the compiler, the Prelude, clingon, CFFI and the plain-CL runtimes.
- **`tools/build/image.lisp`** saves that as an image on SBCL.
- **Elsewhere**, image.lisp writes `build/<lisp>/<dialect>/yale-haskell` as a
  shell script. It starts the Lisp on `tools/build/start.lisp`, which loads
  the compiled files from `$Y2` and calls the CLI with the arguments after `--`.
- **Stale builds:** the launcher script refuses to start a build whose
  sources are newer than the build. Otherwise the launcher would recompile
  them, and parallel test runs corrupt the fasls that way.
- **Running the build steps:** the Makefile's `RUN_LISP` runs each step:
  - ECL: `ecl --shell`;
  - ABCL: `java … org.armedbear.lisp.Main`, run directly for `-Xss` and
    through `tools/build/abcl-run.lisp`, so that an error gives exit status 1.

### What changed for portability

- **Feature tests:** `#+(or sbcl ...)` lists in the mumble layer include
  `ecl abcl`. `define-setf-method`/`defconstant` use the ANSI versions.
- **`eval-when` situations** use the ANSI keywords. ABCL ignores the old
  `(eval compile load)` symbols, so local macros were never defined.
- **Host helpers** in cl-definitions.lisp, exported from MUMBLE:
  - `char-general-category`: SBCL and the JVM know Unicode. ECL uses an
    approximation that is exact for ASCII.
  - `host-unicode-case-function` (special cases include µ→Μ).
  - `wrap-signed` (Data.Bits).
  - `rational->float`, which rounds ties to even. ECL rounds 10^23 wrongly.
  - `simple-string-of`: ECL's `namestring` returns non-simple strings.
  - `host-pid`.
- **ECL runtime fixes:**
  - IEEE infinities and NaN come from `ext:`.
  - Float traps are masked through `ext:trap-fpe`.
  - `.fas` fasl type: `.o` collided with ECL's intermediate object file.
- **base-runtime.lisp** uses uiop (processes, directories) and CFFI
  (`getenv`, `setenv`, `mkdir`, `access`) instead of sb-ext/sb-posix. It has
  portable fallbacks when CFFI is unusable (feature `:yale-cffi`).
- **ABCL-specific:**
  - Its own `LISP` package exports all of CL. It can't be renamed, because
    its autoloader uses the name.
  - Mumble's exports are recorded in `build/abcl/src/mumble/mumble-exports.lisp`
    and replayed before loading the fasls.
  - `define-mumble-synonym` resolves autoload stubs before copying them.
  - `define` of a variable expands to `defparameter` + `setq`: ABCL leaves
    defparameter initforms unexpanded.
  - Generated code uses `(safety 1)`: `(safety 0)` produces JVM VerifyErrors
    (Prelude's formatRealFloat, Complex magnitude).
  - `src/cli/abcl-with-user-abort.lisp` stands in for with-user-abort,
    which clingon needs but which does not support ABCL.

## ECL: the 7 failures of 2026-10-09

(1, 3, 4 and 5 are fixed; 2 is the width of Int, above.)

1. **deep-recursion, tail-calls, cputime:**
   - The C stack overflows. ECL runs on the main thread, whose stack macOS
     caps at 64 MB (`ulimit -s hard`); SBCL is given 512 MB.
   - Threads did not help: they crashed even at modest depths.
   - On Linux the hard limit is usually unlimited, and the launcher then asks
     for 1 GB.
2. **show-integral:** fixnums are 62-bit, so `minBound :: Int` differs.
   - Make the test host-independent, or accept per-host output.
3. **directory:** the `#-sbcl` branches of src/runtime/system-prims.mumble are
   weak. Unix-style errors are missing, the listing is wrong and renaming a
   directory fails.
   - Replace those branches with CFFI calls (mkdir, rmdir, unlink, rename,
     opendir, getcwd, chdir, access, chmod, stat) in a plain-CL file loaded
     after CFFI, as base-runtime.lisp does.
   - `stat`'s struct layout is per platform (darwin vs. linux).
   - errno → IOError kinds can use hard-coded numbers; they agree on darwin
     and linux except EDQUOT.
   - Doing this for SBCL too would remove the sb-posix code.
4. **marshalling (FFI):** a segfault in a CFFI call on ECL after the first
   result. Investigate in src/ffi/ffi-runtime.lisp.
5. **repl/session:** `import NoSuchModule` at the prompt prints nothing
   instead of the "Cannot find module" error. Some condition is presumably
   handled differently there.

## ABCL: future work (38 failures)

Left for later.  What was seen:

- **Int is 32-bit** (ABCL fixnums), so Data.Int's Int32/Word32 over Int
  overflow at compile time.
  - Generate Data.Int/Data.Word per host width (tools/gen/gen-intword.py),
    or put the 32-bit types over Integer.
- **Runtime errors and other diagnostics go to stdout,** not stderr: about
  15 of the failures (runtime-error, pattern-match-failure, records-*,
  modules/* error tests).
  - Check how `*error-output*` / `*error-output-port*` reach the JVM's
    System.err in start.lisp.
- **There is no FFI:** CFFI needs JNA, which is not installed (abcl-contrib
  can fetch it through Maven).
- **Unicode:** check unicode-chars and unicode-source against the Java
  tables.
- **Floats:** float-ieee and numeric-misc fail. ABCL does not trap, but
  `float-nan-like` etc. need checking.
- **Stack depth:** deep-recursion, deep-stack and tail-calls fail. The
  launcher passes `-Xss512m`, but ABCL does not eliminate tail calls.
- **Startup takes ~20 s.** Most of it is loading fasls. An ABCL jar of the
  system, or ASDF's `program-op`, might help.
- **The remaining failures** (system/*, cputime, random, blackhole-loop)
  have not been examined.

## The unit cache on ECL and ABCL

Compiled units are cached between runs (src/compiler/csys/unit-cache.mumble).
This is tested on SBCL only.
- Cached units are written with `compile-file`. On ECL that runs the C
  compiler for each unit, so a cold run is slow; later runs load the
  `.fas` files.
- The in-core path (`load-code-in-core` in compiler-driver.mumble) goes
  through a temporary file only on SBCL. There `eval` of a whole program
  is about 14 times slower than `compile-file`; other Lisps still use `eval`.
- Check `rename-file-replacing` (cl-definitions.lisp) on each Lisp: the
  cache relies on renaming over an existing file.

## ECL build repair of 2026-12-01 (YHS-0.7a)

ECL 26.5.5 could not build the current Haskell 98 image because C API value
imports used SBCL process and environment APIs from compiler code. The C API
value compiler now uses the Mumble host helpers for the temporary directory,
process ID and subprocess output; `ffi-capi-build` uses UIOP to build and
capture the C stub on each supported host. The image also had unguarded
SBCL-only base-runtime calls and an incomplete stand-in SB-POSIX export list;
host APIs now sit behind Mumble helpers, with explicit unsupported-operation
paths for file-descriptor waiting and pipe creation on non-SBCL hosts.

Verification on this machine: `make LISP=ecl` passed; `capi-value.hs` ran
directly under ECL and printed its expected three lines; `capi-header-function.hs`,
`base-refs.hs` and `weak-pointers.hs` passed with `tests/run-tests -t 600`.
The runner's extra standalone `-o` executable check still fails on ECL, and
the full ECL suite was not run. SBCL's full suite passed 941 tests and its
Haskell 1.2 suite passed 20 tests. No new ECL full-suite count is claimed.

## Initial CCL support of 2026-12-01 (YHS-0.7b)

Clozure CL 1.14 on macOS arm64 now has a Makefile host selection and launcher.
The Mumble layer recognizes CCL's Common Lisp package and ANSI interfaces,
assigns its own build directory, and supplies the host operations needed by the
current compiler. CCL weak pointers use its documented weak-key hash tables.

Verification so far: `make LISP=ccl` and `make LISP=ccl haskell-1.2` both built
the compiler, Prelude and launchers. The Haskell 98 `smoke/hello.hs` output
matched its fixture. The CCL runs of `capi-value.hs`, `base-refs.hs` and
`weak-pointers.hs` passed. CCL's exit cleanup otherwise adds a final newline
when a program leaves its output column nonzero; the CCL exit helper now resets
the tracked output column, and the Haskell 1.2 demo output matches its fixture.
The Haskell 1.2 suite's language tests and CLI checks pass. Its one remaining
runner failure is the separate `yale-haskell build -o` probe: that path is
implemented only for SBCL and no standalone executable is created on CCL. The
full CCL Haskell 98 suite has not been run, and no CCL suite baseline is
claimed.

## Hermetic SBCL image build cache (YHS-0.9)

ASDF's default FASL cache was outside the checkout at
`~/.cache/common-lisp/`. The SBCL image build now maps those outputs to
`build/sbcl/asdf-cache/`, which `make clean` removes. A cold `make clean &&
make` succeeded in 185.60 s while ECL/ABCL suites were running; it produced
195 FASLs in the local cache, and a follow-up check confirmed `make clean`
removed it. The final quiet SBCL gate passed 941 tests; see
`notes/YHS-0.9.md` for the full timing and retry history.

## Linux SBCL stack overflow (YHS-0.1b)

Linux CI reached the batch memory-fault fallback but failed inside it. The
fallback now compares the fault address with SBCL's decoded control-stack
boundary and uses Mumble's `integer?` and `begin` forms. A fault near the
stack boundary exits with status 2. Other memory faults retain status 1
and their original diagnostic. The `system/stack-overflow.hs` regression
continues to check the end-to-end behavior.

## Next steps

1. **ABCL:** run the suite, now that threads, primops and POSIX calls have a
   portable form (they need CFFI there, so JNA).
2. **Make the Int width a host constant** everywhere
   (`most-positive-fixnum`). Data.Bits already does this; Data.Int/Data.Word
   and the tests remain.
3. **CCL**, as a third Lisp.
4. **ASDF `program-op` build** (doc/ASDF-PORTING.md). On ECL it could
   produce a real executable instead of the launcher.
5. **CI on each Lisp.**
