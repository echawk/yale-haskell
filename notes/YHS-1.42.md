# YHS-1.42: units compiled in several processes

Of the 70 s in which the Koka compiler (59,000 lines) and its library modules compile from an empty cache, 63 are the
Lisp compiler's, spread evenly over its phases.  It compiles one thing at a time in an image, so the units are divided
over processes.

- `-j N`, `$YALE_HASKELL_JOBS`; 0 is one process per processor.  The default is one per processor, at most four.
- `csys/build-plan.mumble` finds the stale units from the sources' headers, and what each waits for; a cycle of modules
  is one unit, as it is compiled.  `src/cli/jobs.lisp` (plain Common Lisp, UIOP only) writes the plan to a directory,
  starts the executable again with the same arguments and `$YALE_HASKELL_PLAN`, and waits.  The processes take units
  from the plan, longest chain first, and agree by files made exclusively.
- **Nothing rests on the plan being right.**  Each unit is checked where it is compiled and again by the process that
  loads the program, which compiles what is missing; so a unit with an error is compiled there again, and the error is
  reported as without `-j`, the same one.
- Fewer than four stale units, or a plan that is one long chain: no processes.
- Ended by ^C or a signal, the others stop after their present unit and remove the plan.
- `make warm` is one program that imports the common modules now.

Four processors, SBCL 2.6.10, empty cache:

| | `-j 1` | `-j 2` | `-j 4` |
|---|---|---|---|
| Koka | 74 s | | 26 s |
| a program that imports 208 library units | 24.5 s | 15.5 s | 9.6 s |
| State, Map and Text | 11.7 s | | 6.0 s |
| `make warm` (16 s before) | | | 12 s |

Everything cached: Koka starts in 2.6 s where it took 2.5 (the plan is made to find that nothing is stale).  Memory for
Koka: 2.4 GB resident over the five processes, the pages of the image that they share counted in each.

Not done: the interactive system compiles by itself; not run on ECL or ABCL.

Tests: `tests/cache/many-modules` (output from GHC 9.4.7), four processes: a cycle with an hs-boot file, a splice that
runs another module, one module changed at a time.
