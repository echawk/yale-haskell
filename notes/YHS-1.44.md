# YHS-1.44: the library image

A program's start was mostly the loading of its library modules' compiled files: 1.4 s for one that imports 94 common
modules, 62% of it in SBCL's loader.  An image starts in no time, whatever it holds.

- `tools/build/warm` (a part of `make` now, unless `WARM=no`) compiles the common modules into the unit cache as before,
  and then saves `build/sbcl/haskell98/yale-haskell-library`: the executable with them loaded.
- `yale-haskell` runs a program in it by itself (`src/cli/startup.lisp`) when it was made from this very build and the
  program is a modern one.  Not the interactive system and not `yale-haskell build`.
  `YALE_HASKELL_LIBRARY_IMAGE=no` leaves it out.
- To the compiler the modules are like those that an earlier compile of the same session loaded
  (`csys/unit-cache.mumble`), so their dates are checked as ever.
- What can't be done there is done by the plain executable, which starts over with the same command, before anything of
  the program has run: another mode of compiling, no cache, a library module that has changed, and a program with a
  module that has the name of one in the image, since that would take the other's place for the library too.
- SBCL only: the others have no such executables and load modules from the cache.

**Mended:** in a session that compiled twice, the instances of a library class read from the cache were counted twice
(`link-instances` cleared those of classes that it was never told of), so that a class with one instance seemed to
have two: after a program with Data.Text.Lazy, `printf` in an IO block was an error at the prompt.  And a block of
memory (YHS-1.43) that a Template Haskell splice had begun was still the current one in an executable made by
`yale-haskell build`.

## Measured (SBCL 2.6.10, four processors, units cached; seconds and resident MB)

| | before | with the image |
|---|---|---|
| hello world | 0.08, 97 | 0.03, 93 |
| State, Map and Text | 0.53, 297 | 0.10, 129 |
| 94 library modules | 1.45, 400 | 0.22, 189 |
| encode and decode of YHS-1.43, whose binary is not in the image | 1.29, 393 | 0.40, 322 |

A million insertions in a map take as long in both (0.74 s and 0.74 to 0.81).  `make` takes 20 s more from an empty
cache; the image is 185 MB on disk.

Tests: `tests/run-tests`' own (a module named as a library module), `repl/second-load`.
