# Plan: from mumble to Common Lisp

Goal: the compiler as ordinary Common Lisp — easier for newcomers,
portable, usable as a library — without a big-bang rewrite.

**Status (2026-12-29): a sketch.  Nothing is converted.**  The owner wants
it after the current speed and conformance work, in portable Common Lisp;
this says in which order, what guards each step, and what it changes for
calling between Haskell and the other languages that run on Common Lisp.

## Where we are

| Part | Files | Lines |
|---|---:|---:|
| The compiler, `src/compiler/**/*.mumble` | 157 | 58,000 |
| The runtime, `src/runtime/*.mumble` | 10 | 3,500 |
| Mumble's own library in mumble (`format`, `pprint`, units), `src/mumble/*.mumble` | 6 | 3,400 |
| Mumble's macros and functions in Common Lisp, `src/mumble/cl-*.lisp` | 8 | 3,100 |
| Already Common Lisp: `src/base`, `src/cli`, `src/ffi`, `src/liquid` | | 9,400 |

Mumble is a thin layer over Common Lisp, not a language of its own: 157 of
its 372 definitions are Common Lisp's own under the same name, most others
are renamings, and 27 are macros.  Everything is Lisp-2, `'#f` *is*
`nil`, `'#t` *is* `t`, and code already calls Common Lisp as `lisp:foo` in
1,700 places.  So **a file can be converted alone**, and one that has been
calls and is called by those that have not.

Good things to keep, as a small Common Lisp library
(`yale-haskell/support`), because the compiler is built on them:
- `define-struct` (150 uses): the syntax tree and the intermediate codes,
  with slot types, defaults and bit slots;
- `define-walker` and the walker methods (79): the passes over them;
- `define-compilation-unit` (25): the order of the files.  ASDF can take
  this over at the very end.

The rest has a direct counterpart: `define` is `defun` or `defparameter`,
`dynamic-let` (193) a `let` of specials, `define-integrable` (58) an inline
function, `define-syntax` (241) `defmacro`, `cond`'s `else` is `t`.

## What makes it safe: compare the expansions

The tests alone are a weak guard for a change of 58,000 lines that is meant
to change nothing.  There is a much stronger one.  Both versions of a file
are Common Lisp once their macros are expanded.  So:

> **A converted file is right when its full expansion is the same as the old
> file's,** up to the names of generated symbols and the package a symbol is
> in.

`tools/mumble2cl/same-expansion` would read both, expand every macro (with
`sb-cltl2:macroexpand-all`; only this tool needs SBCL, not the compiler) and
compare.  It answers in seconds, names the first form that differs, and
leaves no room for "looks right".  Two things follow:

- Convert first and improve later.  A step that only converts must show equal
  expansions; a step that improves the code is another commit, judged by the
  tests.
- `'#f` and `'()` need no decision during conversion.  Both become `nil`, as
  they are today.  Where a function's result is a list *and* a flag, that is
  an improvement for later.  (There were two such faults in the GRIN work.)

The other guards, for the steps that do change something:

| Guard | Catches | Cost |
|---|---|---|
| `YALE_HASKELL_LINT=1`: the scopes, arities and representations after every pass | a pass that produces wrong code | 3% more compile time |
| `make SAFE=1` | a wrong type declaration in the runtime | slow programs |
| `tools/conformance/metamorphic.py` | a pass whose result differs from no pass | 10 minutes |
| `bench/compile-time`, `bench/compare-ghc` | a slower compiler or slower programs | minutes |
| `tests/embed/lint.lisp`, and more like it | a pass, on code made by hand | seconds |
| The own tests and GHC's | the rest | 5 and 10 minutes |

## Stages

Each ends with everything green and pushed, and the work can stop after any
of them without leaving a half-changed compiler.

0. **The tools.**  The converter, which edits the text and keeps comments and
   layout (a `read` and `print` would lose them), and `same-expansion`.  Try
   both on `depend/` (2 files, 170 lines).
1. **The support library.**  `define-struct` and the walkers in a Common Lisp
   package of their own, with mumble's macros defined on top of them, so that
   converted and unconverted files share one set of structures.
2. **The back half,** where the checks between passes are best: `flic/`,
   `grin/`, `backend/` (24 files, 9,100 lines).
3. **The runtime** (3,500 lines).  Compiled programs spend their time here, so
   the benchmarks decide, not only the expansions.
4. **The middle:** `cfn/`, `depend/`, `prec/`, `derived/`, `tdecl/`, `type/`,
   `typed/`, `import-export/`, `th/` (56 files, 21,900 lines).
5. **The front and the driver:** `parser/`, `ast/`, `util/`, `printers/`,
   `top/`, `csys/`, `command-interface/`, `liquid/` (76 files, 27,000 lines).
6. **Take mumble away:** its `format` and `pprint` (2,500 lines) become Common
   Lisp's, which changes the text of dumps and needs its own review; the
   private readtable and `MUMBLE-USER` go; ASDF replaces the compilation
   units.  Then split the one package into a few with real exports.

Stages 2 to 5 are mostly the converter's work and the expansion check's.
The thinking is in 1, 3 and 6.

**Rules while it runs.**  No file is in both forms.  Nobody edits a directory
that is being converted.  New files are written in Common Lisp from stage 1
on.  Everything must build on SBCL and ECL; SBCL's fast paths stay behind
`#+sbcl` in `src/base/host-runtime.lisp`, as now.

## Or Scheme, on quasischeme?

It is a fair question: mumble looks like Scheme, and quasischeme compiles
Scheme to fast Common Lisp.

| | Common Lisp | Scheme on quasischeme |
|---|---|---|
| How close is mumble? | It is Common Lisp with other names. The converter is mostly renaming, and equal expansions prove it. | It looks like Scheme but is not: two namespaces, `setf`, special variables, `nil` as false *and* the empty list, `lisp:` calls in 1,700 places. |
| The hard part | `format` and `pprint` | `#f` is not `()` in Scheme. Each of 1,700 `'#f` and every test of a list must be decided by hand, and no expansion check can confirm it. |
| What the hard part buys | Little | It would find real confusions of false and empty. |
| Portability | Every Lisp that runs the compiler today | The compiler's own code would also run on Chez or Guile. But what it *produces* is Common Lisp, so a Lisp is needed all the same, until there is a back end for Scheme. |
| Building it | Any Lisp with ASDF | quasischeme first, then this. A fault there would stop work here. |
| Speed of the compiler | As today | About the same; Scheme's exact arithmetic and arity checks cost something, where today's declarations are trusted. |
| What it is good for | A compiler that Lisp programs load as a library | A large real program for quasischeme |

**Recommendation: Common Lisp.**  The reasons are the third and the first
row's last halves: it can be proved step by step, and it needs nothing new.
The fun half of the idea can be had cheaply: once stage 2 is done, port
`flic/` alone (9 files, 1,000 lines) to Scheme as a benchmark and a test *for
quasischeme*.

## Calling between Haskell, Common Lisp, Scheme and Standard ML

The aim is that Common Lisp is what holds the languages together.  yale-haskell,
quasischeme and cl-sml all run in a Lisp image and all produce Common Lisp, so
their programs can already live in one process.  What they cannot do is call
each other conveniently, and the compiler's language decides only part of that:

- **It does not decide how values look.**  A Haskell list is a lazy
  constructor, a Scheme list a pair, an ML list its own.  That is the
  *runtime's* business.  Converting the compiler neither helps nor harms.
- **It decides how the compiler is reached.**  `#@hs{ ... }#`
  (doc/EMBEDDING.md) calls it at read time.  The same from Scheme or ML needs
  an ordinary Lisp function: source text and expected type in; form, type and
  conditions out.

| Choice | Haskell and Common Lisp | with quasischeme | with cl-sml |
|---|---|---|---|
| Stay with mumble | Works; the whole compiler is one package, with its own readtable | The same Lisp functions | The same Lisp functions |
| **Common Lisp, a few packages with exports** | **Helps most:** a documented API, conditions with places instead of printed errors, types as Lisp objects that other tools can read | Helps: Scheme imports it as a Lisp package | Helps most of the three: both sides have static types, so an ML signature can be made from a Haskell one by a program |
| Scheme on quasischeme | Harms a little: Lisp calls the compiler through quasischeme's names and conventions, and must load quasischeme even to run no Scheme | Helps: one language on both sides | Harms a little: goes through Scheme to get to Lisp |

Three things in the stages serve calling between them.  Each costs little if done
then and much if added later:

- Stage 1: the types of an interface as plain structures with exported
  readers, so that another compiler can ask "what is `M.f`'s type?".
- Stage 3: one file that states how the runtime represents functions,
  thunks and data, and has the conversions both ways.  Today these facts are
  spread over the runtime and the back end.
- Stage 6: the exported API is a package that needs neither the REPL nor the
  command line.

A plan for calling between all four is its own subject; the owner has put it off.
`foreign export lisp` (LISP-INTEROP.md) is its natural first step here.

## Alongside, from the `todo`

- The REPL writes Scratch files, and the compiler `.fasl` and interface files.
  An in-memory mode (source from a string, code loaded without a file) would
  serve the REPL and the Lisp API.
- The compiler's settings are globals.  One object that the command line, the
  REPL and the API set would let two compilations with different settings live
  in one image.
