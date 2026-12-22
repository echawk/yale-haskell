# Random-program fuzzer

Random, well-typed, terminating Haskell programs whose output GHC and Yale
Haskell must agree on (doc/harness/roadmap.md §7.2).  Python 3's standard
library, and `ghc` on `PATH`.

```sh
tools/fuzz/run --seed 1 --count 100              # compare; exit status 1 on a difference
tools/fuzz/run --seed 1 --count 400 -j 4 --no-reduce --limit 420    # time-boxed
tools/fuzz/run --seed 1 --print 7                # the text of one program
tools/fuzz/run --seed 1 --first 7 --count 1      # one program again, reduced
tools/fuzz/run --seed 1 --count 100 --ghc-only   # test the generator itself
python3 -B tools/fuzz/test_fuzz.py               # unit tests
```

A program is run by default, with `-O`, with `--backend flic` and with
`-g none` (the configurations of `tools/conformance/metamorphic.py`), or with
each pass off alone too (`--passes`).  A difference is saved in
`build/fuzz/SEED/INDEX/`: `program.hs`, `reduced.hs`, GHC's output, each
configuration's, and `report.txt`, which names the pass that makes it.

| File | |
|---|---|
| `syntax.py` | programs as trees, the bounds analysis, the printer |
| `generate.py` | `generate(seed, index)`: always the same program |
| `oracle.py` | running GHC and Yale Haskell |
| `reduce.py` | the reducer |

Every `Int` stays within 2^61, as Yale Haskell's has 63 bits.  About one
program in 500 is still rejected by GHC (a name or layout slip of the
generator); it is reported and left out.
