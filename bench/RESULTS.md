# Benchmark results

## Baseline (before any eval/apply work)

- Date: 2026-10-07
- Commit: 3f1e72e (branch `ng`, unmodified compiler)
- SBCL 2.6.9, Apple M4 (arm64), macOS
- `bench/run-bench`, 3 runs per program, Haskell 98 dialect
- Fixed overhead (hello world: image start-up plus trivial compile):
  min 0.079 s, median 0.084 s.  Compile time is not reported separately
  (see README), so `min-ovh`/`med-ovh` = total minus that overhead.

| program | min (s) | median (s) | min-ovh | med-ovh | check |
|---|---|---|---|---|---|
| bigint    | 0.897 | 0.903 | 0.818 | 0.819 | ok |
| integrate | 0.960 | 0.979 | 0.881 | 0.895 | ok |
| ioloop    | 2.316 | 2.847 | 2.237 | 2.763 | ok |
| nfib      | 1.160 | 1.503 | 1.081 | 1.419 | ok |
| queens    | 1.771 | 2.072 | 1.692 | 1.988 | ok |
| sieve     | 1.472 | 1.775 | 1.393 | 1.691 | ok |
| tree      | 1.902 | 1.962 | 1.823 | 1.878 | ok |
| wheel     | 1.287 | 1.324 | 1.208 | 1.240 | ok |

Expected outputs were also cross-checked against an independent Python
implementation (nfib, queens count, primes, Hamming, Integer results,
Simpson integral).  Timings vary by up to about 25% run to run (nfib,
ioloop, sieve, queens); use several runs.

## Optimizer enabled for user programs (2026-10-08)

Until this change `tools/build/image.lisp` compiled user programs with
`*optimizers* '()`: no inlining, no strictness-based unboxing, and every
overloaded operation through a dictionary (only the prelude was
optimized).  The baseline above therefore measured unoptimized code.
With `*all-optimizers*` the test suite passes unchanged, and nfib(32)
went from about 1.2 s to 0.05 s; queens(11) from 1.7 s to 0.04 s.  nfib
and queens were enlarged (nfib 40, queens 12) so they still measure
something; the other programs are unchanged.

- Commit: optimizer change on `ng` (after e9ac14d), SBCL 2.6.9, Apple M4
- The machine was noticeably slower than on 2026-10-07 during this run
  (the old baseline image also ran ~1.5x slower then), so compare
  numbers taken in the same session only.

```
runs per program: 3;  fixed overhead (hello world): min 0.113 s, median 0.119 s
program           min   median    min-ovh  med-ovh  check
bigint          1.282    1.284      1.169    1.165  ok
integrate       0.360    0.374      0.247    0.255  ok
ioloop          2.961    3.082      2.848    2.963  ok
nfib            0.956    1.041      0.843    0.922  ok
queens          1.122    1.145      1.009    1.026  ok
sieve           1.405    2.157      1.292    2.038  ok
tree            0.984    0.986      0.871    0.867  ok
wheel           0.806    0.846      0.693    0.727  ok
```

## P1 thunks, then inlined mumble primitives (2026-10-08)

P1 (thunks distinguishable from data, blackholing) was measured against
`ng` with the optimizer on, interleaving old and new runs, best of 3:
within noise everywhere, tree -21% and ioloop -8%.  A first version with
a struct thunk (4 words on SBCL/arm64) and mumble's `eq?`/`pair?` in the
hot path was 15-60% slower; profiling showed those mumble predicates
were full function calls.

Cause: `define-mumble-function-inline` (src/mumble/cl-support.lisp)
used `proclaim` at load time, so no inline expansion was ever recorded
for mumble's primitives (`eq?`, `pair?`, `null?`, `car`...).  With
`declaim`, same session, total minus overhead:

```
bigint      0.707 ->  0.697  (-1%)
integrate   0.147 ->  0.132  (-10%)
ioloop      1.449 ->  1.205  (-17%)
nfib        0.563 ->  0.578  (+3%)
queens      0.506 ->  0.421  (-17%)
sieve       0.956 ->  0.766  (-20%)
tree        0.704 ->  0.544  (-23%)
wheel       0.734 ->  0.534  (-27%)
```

## P2 eval/apply (2026-10-08)

Function values became `fun` structs (arity + fixed-arity entry), unknown
calls `apply-1`..`apply-4`/`apply-n` instead of `&rest` closures,
constructors as values and nullary constructors preallocated.  Measured
against `0ad4c55`, alternating old and new images, total minus
overhead, median of 3, two rounds each (the machine was slower than in
the previous session):

```
             base (2 rounds)    P2 (2 rounds)
bigint       1.612  1.570       1.351  1.444   (-10%)
integrate    0.334  0.347       0.344  0.443   (noise; 5-run repeats go both ways)
ioloop       2.875  3.143       2.330  2.616   (-15%)
nfib         1.120  1.180       1.116  1.168   (same)
queens       1.055  1.058       0.940  1.034   (-3% in 5-run repeats)
sieve        2.139  2.290       1.386  1.398   (-37%)
tree         1.534  1.490       1.285  1.298   (-15%)
wheel        1.277  1.251       0.759  0.748   (-40%)
```

## P3 case recovery and strict seq (2026-10-08, numbers pending)

P3 (CL `case` from `if` chains) measured within noise on the existing
programs, which dispatch almost only on lists and Bool (two-way, left
as `if`).  `interp.hs` was added as a dispatch-heavy program, but its
time was dominated by `seq`: `strict1` was `Strictness("S,N")`, so
``x `seq` e`` built a thunk for `e` every step and the interpreter loop
was analysed as lazy in its registers.  With `seq` strict in both
arguments, interp went from about 1.40 s to 0.85 s total (one
unloaded run each).  Proper P3 and seq numbers wait for a quiet
machine.

## P5 step 1: Int/Integer division primitives, eval inlining (2026-10-08)

Profiling (`make profile FILE=…`) showed `mod`/`div` on Int going
through the Report's class defaults (`default-divMod`, `signumReal`:
thunks and closures per call), 30-50% of sieve, wheel, interp and tree;
and `force` as a full call, 8-21% self time everywhere.  `Integral
Int`/`Integer` now define quot/rem/div/mod/divMod with primitives (CL
truncate/rem/floor/mod), and GRIN emits `eval` as the inline
`force-inline` test.

The machine was loaded (load average 12-17), so these are CPU seconds
(user+sys, whole process including ~0.15 s start-up), P4 (9e60a16) vs
P5 alternating, three runs each:

```
            P4                  P5
nfib        1.37 1.34 1.35      1.37 1.37 1.36
queens      1.46 1.34 1.43      1.17 1.11 1.21    -18% (eval inlining)
sieve       1.90 1.87 1.97      0.27 0.27 0.27    7x
tree        1.55 1.62 1.63      1.08 1.10 1.16    -30%
wheel       1.12 1.17 1.08      0.18 0.19 0.17    6x
integrate   0.60 0.57 0.59      0.63 0.58 0.58
interp      1.19 1.35 1.28      0.46 0.47 0.46    2.8x
ioloop      2.92 2.79 2.93      2.41 2.47 2.64    -13%
bigint      1.72 1.70 1.72      1.71 1.81 1.89
```

Allocation during main (bytes consed, independent of load): sieve
1508 MB -> 133 MB, wheel 1219 -> 14, interp 844 -> 178, tree 866 -> 574;
queens, integrate and ioloop unchanged.

## P5 step 2: even/odd, show for Int/Integer, chunked string conversion

Further profile-driven fixes: `even`/`odd` were class defaults (22% of
integrate); `show` on Int/Integer peeled digits with `quotRem n 10`
(quadratic on bignums, half of bigint) and now prints with Lisp; and
`make-haskell-string` built one thunk per character, now one per
32-character chunk (ioloop's top entry).  CPU seconds, P4 vs now,
alternating (load average ~17):

```
            P4                  now
integrate   0.58 0.59 0.60      0.49 0.51 0.46    -17%
ioloop      3.13 3.19 2.99      2.06 2.03 2.08    -34%
bigint      1.70 1.81 1.84      0.50 0.56 0.50    3.4x
tree        1.72 1.68 1.79      1.22 1.15 1.06    -32%
queens      1.32 1.32 1.44      1.12 1.16 1.17    -15%
```

## P5 complete: speculation and constant folding (2026-10-08)

GRIN passes (src/compiler/grin/grin-opt.mumble): `encode-double`
of literals folded at compile time; `delay` of a literal, of an
evaluated variable, or of `eval v` removed; and speculation (dynamic
cheap eagerness): a suspended small expression of total Int/Char (and,
in Haskell 98, Float/Double) primitives is computed at once when its
inputs are already evaluated.  Lazy numeric accumulators (integrate's
orbit) stay evaluated: allocation 213 MB -> 65 MB.

Final P4 (9e60a16) vs P5, CPU seconds (user+sys, whole process), machine
quiet (load ~2.7), alternating:

```
            P4                  P5
nfib        0.60 0.65 0.64      0.62 0.62 0.65
queens      0.58 0.55 0.55      0.45 0.44 0.46    -20%
sieve       0.73 0.75 0.73      0.10 0.09 0.10    7x
tree        0.64 0.63 0.63      0.37 0.38 0.40    -40%
wheel       0.51 0.52 0.52      0.06 0.06 0.07    8x
integrate   0.24 0.24 0.24      0.07 0.07 0.07    3.4x
interp      0.50 0.50 0.53      0.17 0.18 0.17    2.9x
ioloop      1.33 1.27 1.29      0.82 0.82 0.83    -36%
bigint      0.75 0.74 0.74      0.19 0.19 0.20    3.8x
```

## P6 feasibility: whole-program compilation, and the gap to GHC (2026-10-08)

**Whole-program by source.**  A program can be compiled as extra modules
of the Prelude unit (a `.hu` with `:prelude`, every Prelude source and
`Main`), giving one big FLIC let for the optimizer and GRIN.  It works
unchanged, but with today's passes it is never faster and sometimes
slower than separate compilation.  Run-only CPU seconds (main only,
same harness, two runs):

```
            separate        whole-program
nfib        0.82 0.83       0.83 0.82
queens      0.54 0.57       0.67 0.64
sieve       0.05 0.05       0.19 0.16
tree        0.60 0.58       0.77 0.65
integrate   0.03 0.03       0.09 0.09
ioloop      1.30 1.26       1.42 1.26
bigint      0.19 0.20       0.31 0.31
```

**The gap to GHC 9.14** (same programs, `Data.Array` for `Array`), CPU
seconds of the compiled program:

```
            Yale (run)   GHC -O0   GHC -O2
nfib        0.82         8.5       0.42
queens      0.55         2.95      0.21
sieve       0.05         0.08      0.03
tree        0.59         0.67      0.40
wheel       0.01         0.07      0.01
integrate   0.03         0.62      0.17
interp      0.18         0.37      0.07
ioloop      1.28         0.21      0.19
bigint      0.20         0.14      0.11
```

Compute benchmarks are within 1.5-2.6x of GHC -O2 (integrate is faster,
thanks to speculation); the one large gap is ioloop (6.7x), which is I/O,
`lines` and `read` in the libraries, not something whole-program
analysis addresses.

## Fast decimal read for Int/Integer (2026-10-08)

ioloop was the one large gap to GHC (6.7x).  Its profile was dominated
by the Report's `readSigned readDec` (general `lex`, several list
comprehensions per number).  `readSignedDec` (PreludeNumeric) takes a
fast path for spaces, an optional `-` and decimal digits when nothing
can continue the number token, and otherwise the Report definition;
tests/haskell98/prelude/read-integral.hs checks they agree.  ioloop
allocation 2.16 GB -> 0.91 GB; CPU, alternating with a984b68:
1.00 0.99 1.01 -> 0.49 0.48 0.51 (2x).

## Self-local calls, code quality for programs, representation types

GRIN emission: a function that calls itself is emitted with its body as
a `labels` function of the same name, so self-calls are local calls (a
5-argument self tail loop runs 4x faster in plain SBCL).  Programs run by
bin/yale-haskell are compiled in-core, which never applied
`*code-quality*`: they got SBCL's default policy (speed 1, safety 1)
while the Prelude got speed 3, safety 0; now both do.  And the minimal
representation types of section 9: strict Int/Char parameters of
top-level functions are declared fixnum (Double/Float likewise).
New benchmark `loop` (strict 5-accumulator loop), CPU seconds vs
a984b68: 0.52 -> 0.26 (GHC -O2: 0.22).  The other benchmarks are
unchanged: their time is allocation, laziness and non-tail calls.

## Inline Ix index/inRange for Int, Char, Integer

Array indexing called `i-Ix-Int-index/OPT` (and `inRange`) per access;
only `range` had an `Inline` pragma.  With `index` and `inRange` inlined
too, interp's run time (main only) 0.162 -> 0.104 s.

Run-only CPU seconds vs GHC 9.14 -O2 at this point (quiet machine):

```
            Yale    GHC -O2
nfib        0.60    0.27
queens      0.38    0.14
sieve       0.04    0.01
tree        0.29    0.19
wheel       0.01    0.00
integrate   0.02    0.14
interp      0.10    0.06
ioloop      0.51    0.14
bigint      0.17    0.09
loop        0.29    0.25
```

## Modern-Haskell benchmarks and bench/compare-ghc (2026-10-10)

`bench/modern/` adds programs that use the libraries and extensions of
the conformance work (all run with `--haskell98 --modern-prelude`):
`mapcount` (Data.Map.Strict, Data.Set, Data.IntMap), `statemonad`
(Control.Monad.State.Strict with a record state), `starray` (a 10^7
sieve in an STUArray), `ioref` (Data.IORef, forM_), `foldable` (derived
Functor/Foldable/Traversable on a rose tree), `existential`
(ExistentialQuantification and a constrained rank-2 argument).

`bench/compare-ghc` runs every bench program with Yale and with
`ghc -O0`/`-O2` (GHC 9.14.1).  Yale's time is the CPU time of running
`main` only (`YALE_HASKELL_TIME=1`: compilation and start-up excluded);
GHC's is the whole process.  Commit 94bd47e plus this section's
library changes, SBCL 2.6.9, Apple M4.  `YALE_HASKELL_PROFILE=1`
profiles `main` (sb-sprof).

First run, before any of the fixes below:

```
program          Yale    Yale MB  GHC -O0  GHC -O2    ratio
foldable        1.918       2104    0.562    0.227     8.5x
ioref           2.617       4853    0.448    0.016   161.9x
mapcount            -  (IntMap.foldr missing)
starray        17.295      37570    2.709    0.051   336.2x
statemonad          -  (control stack exhausted)
existential         -  (constrained polytype: not supported)
```

After the fixes:

```
CPU seconds, best of 3; Yale: running main only
program          Yale    Yale MB  GHC -O0  GHC -O2    ratio  check
bigint          0.157        553    0.083    0.078     2.0x  ok
integrate       0.019         58    0.338    0.105     0.2x  ok
interp          0.073        176    0.240    0.050     1.5x  ok
ioloop          0.405        921    0.127    0.117     3.5x  ok
loop            0.200          0   13.989    0.217     0.9x  ok
nfib            0.580          0    5.871    0.297     2.0x  ok
queens          0.417        674    2.072    0.147     2.8x  ok
sieve           0.039        132    0.048    0.019     2.1x  ok
tree            0.315        584    0.346    0.209     1.5x  ok
wheel           0.006         13    0.056    0.009     0.6x  ok
existential         -          0    0.060    0.022        -  FAIL (constrained polytype)
foldable        1.687       1836    0.560    0.226     7.5x  ok
ioref           0.041          0    0.459    0.015     2.8x  ok
mapcount        0.954       1542    0.335    0.272     3.5x  ok
starray         0.194         80    2.530    0.050     3.9x  ok
statemonad      0.141        418    0.605    0.023     6.2x  ok
```

Yale beats GHC -O0 on every program but bigint and ioloop, and
GHC -O2 on integrate, wheel and loop (speculation keeps the lazy
accumulators evaluated); the Haskell 98 programs are 1.5-3.5x GHC -O2.

What the new programs found and what was done:

- **Tuple patterns were lazy.**  Matching a single-constructor pattern
  did not evaluate the value (`case undefined of (a, b) -> 1` was 1):
  strict State built thunk chains until the stack overflowed, and
  nofib's spectral/simple leaked 4 GB (it now passes: nofib 68).
- **Mutable arrays.**  `freeze`/`unsafeFreeze` went through a list of all
  elements; now a vector copy / no copy (an Array's vector holds the
  same values).  The `MArray` methods, `readArray`/`writeArray`, IO's and
  ST's binds, `thenIO_`, `when` and `unless` are inlined.
- **Optimizer.**  `seq x (\s -> e)` becomes `\s -> seq x e` (eta through
  a bang pattern: an ST loop takes its state argument instead of
  returning a closure each iteration); `getRes`/`getState` of a known
  `returnIO` fold, so an IO result is not a thunk forced at once; a
  single-constructor test is `seq`.  starray: 17.3 s -> 0.19 s.
- **Dictionary functions.**  A method selected from an instance's
  dictionary function applied to dictionaries (`Monad (StateT s m)` at
  `Identity`) folds to the instance method, which then inlines.
  statemonad: 3.9 s -> 0.14 s; ioref (forM_, modifyIORef' inlined):
  2.6 s -> 0.04 s.
- **apply-1..4** pasted their argument forms into both branches,
  doubling code at each level of nested unknown calls (spectral/simple
  then hit SBCL's 2047-functions-per-component limit).

What remains: foldable's `traverse` in `Maybe` (1.4 s of its 1.7 s) and
mapcount's `Ord Int` comparisons inside Data.Map's recursive
operations are dictionary calls in recursive overloaded functions,
which no amount of inlining reaches: doc/plans/SPECIALIZE.md.
`existential` needs constrained polytypes (CONFORMANCE.md).

## Constrained rank-N arguments (2026-10-11)

RankNTypes now allows a context in a polytype (`forall s. Shape s =>
s -> Double`), so `bench/modern/existential` compiles.  An argument
passed on (`twice f = both f`) is eta-reduced back to `f`
(`eta-reduce-dictionary-lambdas`).  `bench/compare-ghc -n 3`, same
machine as above:

```
program          Yale    Yale MB  GHC -O0  GHC -O2    ratio  check
bigint          0.145        553    0.072    0.061     2.4x  ok
integrate       0.018         58    0.347    0.107     0.2x  ok
interp          0.073        176    0.257    0.052     1.4x  ok
ioloop          0.390        921    0.131    0.130     3.0x  ok
loop            0.206          0   13.391    0.200     1.0x  ok
nfib            0.545          0    5.122    0.267     2.0x  ok
queens          0.345        674    1.796    0.145     2.4x  ok
sieve           0.039        132    0.046    0.018     2.2x  ok
tree            0.310        584    0.319    0.188     1.7x  ok
wheel           0.006         13    0.053    0.009     0.6x  ok
existential     0.023         90    0.059    0.021     1.1x  ok
foldable        1.642       1836    0.552    0.215     7.6x  ok
ioref           0.039          0    0.460    0.013     2.9x  ok
mapcount        1.056       1542    0.369    0.295     3.6x  ok
starray         0.218         80    2.574    0.049     4.5x  ok
statemonad      0.135        418    0.587    0.021     6.3x  ok
```

The other programs are within run-to-run noise of the previous table.

## Specialization, case of case, Prelude compare (2026-10-11)

Overloaded functions are specialized at their callers' constant
dictionaries, within and across modules (doc/plans/SPECIALIZE.md);
`let v = if c then K … in if is-constructor/K v …` is rewritten case of
case; Maybe's `fmap`/`>>=`/`return` are `Inline`, and the Prelude's
`Ord` instances for Int, Integer, Char, Float, Double define `compare`
directly.  `bench/compare-ghc -n 3`, load average ~3:

```
program          Yale    Yale MB  GHC -O0  GHC -O2    ratio  check
bigint          0.145        553    0.062    0.059     2.5x  ok
integrate       0.018         58    0.313    0.101     0.2x  ok
interp          0.071        176    0.230    0.048     1.5x  ok
ioloop          0.212        629    0.122    0.114     1.9x  ok
loop            0.197          0   13.230    0.202     1.0x  ok
nfib            0.552          0    5.281    0.273     2.0x  ok
queens          0.379        674    1.891    0.146     2.6x  ok
sieve           0.039        132    0.046    0.018     2.2x  ok
tree            0.304        584    0.320    0.196     1.6x  ok
wheel           0.006         13    0.054    0.010     0.6x  ok
existential     0.023         90    0.059    0.022     1.1x  ok
foldable        1.157       1326    0.548    0.218     5.3x  ok
ioref           0.040          0    0.444    0.015     2.7x  ok
mapcount        0.879       1542    0.380    0.303     2.9x  ok
starray         0.217         80    2.694    0.049     4.4x  ok
statemonad      0.097        332    0.615    0.023     4.2x  ok
```

Against the previous section: foldable 1.64 -> 1.16 s (its derived
`traverse` in Maybe now matches GHC's code; the rest is the derived
`foldr`'s thunks), mapcount 1.06 -> 0.88 s (no `Ord` dictionary calls
left; the time is allocating Map nodes), statemonad 0.135 -> 0.097 s,
ioloop 0.39 -> 0.21 s (`mapM_` specialized at IO).

## Packed Data.Text and Data.ByteString (2026-10-14)

Data.Text was a newtype over a fully evaluated String; it is now a Lisp
string (lib/haskell98/TextPrims.hi, src/base/text-runtime.lisp), and a
ByteString is the same with characters 0..255.  The common operations
(length, index, append, concat, comparisons, slices, search, splitOn,
lines, words, replace, case mapping, strip, map, filter, span, foldl')
are primitives; Data.Text.IO and Data.ByteString's readFile and
hGetContents read the whole file in one piece.  The rest of the API
goes through String.  tests/haskell98/lib/data-text.hs and
data-bytestring.hs check the whole API against GHC 9.14.

New program bench/modern/textproc.hs (build, write, read back, split,
search, case-map and replace a 4.3 MB text):

```
                 Yale run    Yale MB   GHC -O2
before (String)    4.497      4,284     0.115   (3.47 s of it GC)
after (packed)     0.462        432     0.115
```

`bench/compare-ghc -n 3` with everything else (load average ~2):

```
program          Yale    Yale MB  GHC -O0  GHC -O2    ratio  check
bigint          0.157        558    0.067    0.064     2.5x  ok
integrate       0.066        186    0.343    0.112     0.6x  ok
interp          0.087        176    0.252    0.054     1.6x  ok
ioloop          0.473       1068    0.138    0.124     3.8x  ok
loop            0.209          0   14.564    0.202     1.0x  ok
nfib            0.564          0    5.275    0.337     1.7x  ok
queens          0.410        715    2.147    0.166     2.5x  ok
sieve           0.042        132    0.050    0.019     2.3x  ok
tree            0.307        584    0.346    0.220     1.4x  ok
wheel           0.008         13    0.069    0.012     0.7x  ok
existential     0.086        190    0.074    0.027     3.2x  ok
foldable        0.751       1199    0.680    0.253     3.0x  ok
ioref           0.278        560    0.518    0.015    18.2x  ok
mapcount        0.917       1542    0.431    0.338     2.7x  ok
starray         1.220       2274    3.058    0.057    21.5x  ok
statemonad      0.109        341    0.694    0.025     4.3x  ok
textproc        0.462        432    0.167    0.115     4.0x  ok
```

compare-ghc's timing pattern had not matched since the run line gained
its GC time (every program read as FAIL); fixed.  Against the
2026-10-11 table, ioref (0.040 -> 0.278 s), starray (0.217 -> 1.220 s),
ioloop (0.212 -> 0.473 s), existential and integrate are slower.  The
same numbers come from a28af4a, the commit before this round, so the
slowdown came in between 1640aa7 and a28af4a; it is being bisected
(next section).

## let-hoist-lambda with cheap bindings (2026-10-15)

Bisecting the slowdown found in the previous section (a worktree per
commit, starray and ioref timed): both came from ae4da47, which let a
`let` move inside the lambda after it (let-hoist-lambda) only when its
bindings do no work, so that happy's memo table (`f g = \n -> lookup n
table where table = ...`) is not rebuilt per call.  ST and IO code puts
cheap bindings around its state lambdas (field selections, a method
taken from a dictionary, `error` calls), which then stayed outside and
allocated a closure per action.  Such bindings may move again
(optimize.mumble's cheap-to-repeat?, after GHC's exprIsCheap); calls
that build something still do not.  happy: 166 of 166 still match.

```
program        1640aa7   ae4da47   now
starray          0.211     1.380   0.241   (80 MB; 2,274 MB before)
ioref            0.041     0.273   0.268
ioloop               -     0.513   0.464
```

ioref and ioloop are still slow: what stays outside their state lambdas
is partial applications of local functions (`mapM_@spec f xs`,
`go x y`) and method calls, whose arity is not known at that point.
Moving those safely needs GHC's state hack (a lambda over the IO/ST
state token is entered once), which needs the state lambdas marked
when FLIC is built (FLIC's lambda variables carry no types):
GHC-OPTIMIZATIONS.md section 3, item 7.  With the old unconditional
hoist ioref is 0.053 s and allocates nothing.

## Int arithmetic wraps by mask-signed-field (2026-10-15)

`(the fixnum (* a b))` at safety 0 left overflow unspecified: a product
outside the fixnum range was sometimes a bignum (Data.Hashable's
combining step then failed in `fromInteger`), and with constant operands
SBCL's constant folding reported a compile-time error.  `+`, `-`, `*`,
`negate` and `abs` on Int are now `(sb-c::mask-signed-field 63 ...)`,
which SBCL compiles to the plain machine operation (one `MUL` on arm64).
`bench/compare-ghc -n 3` afterwards:

```
program          Yale    Yale MB  GHC -O0  GHC -O2    ratio  check
bigint          0.158        558    0.067    0.062     2.6x  ok
integrate       0.070        186    0.343    0.109     0.6x  ok
interp          0.087        176    0.256    0.052     1.7x  ok
ioloop          0.391        876    0.136    0.126     3.1x  ok
loop            0.202          0   14.437    0.204     1.0x  ok
nfib            0.570          0    5.536    0.274     2.1x  ok
queens          0.374        715    1.954    0.150     2.5x  ok
sieve           0.040        132    0.047    0.017     2.3x  ok
tree            0.300        584    0.323    0.197     1.5x  ok
wheel           0.007         13    0.057    0.009     0.8x  ok
existential     0.072        190    0.063    0.022     3.3x  ok
foldable        0.573       1199    0.580    0.231     2.5x  ok
ioref           0.265        560    0.476    0.014    18.7x  ok
mapcount        0.821       1542    0.365    0.293     2.8x  ok
starray         0.225         80    2.804    0.051     4.4x  ok
statemonad      0.103        341    0.634    0.022     4.6x  ok
textproc        0.430        432    0.153    0.100     4.3x  ok
```

The Int-heavy programs (loop, nfib, sieve, queens) are unchanged.

## One-shot state lambdas (GHC's state hack) (2026-10-15)

A lambda whose parameter is passed where a known function's type has
`SystemState` (a primitive's, `returnIO`'s, any typed global's argument
of type `IO a`, seen through newtypes such as `ST s a`) is entered once
per run of its action, so let-hoist-lambda now moves any binding into it
(optimize.mumble, `state-lambda?`).  ioref's loop `go x = let b = go
(x+1) in \s -> ... b s'` becomes a function of `x` and `s`.  Also fixed
on the way: 6a29fb0 had made IntMap's `natFromInt` a bignum `mod` per key
(mapcount 1542 -> 2053 MB); non-negative keys convert directly again
(3fe16fc).  `bench/compare-ghc -n 3`, before (baseline of this session)
and after:

```
program        before   MB     after    MB     ratio
integrate       0.077   186    0.019    58     0.6x -> 0.2x
ioref           0.256   560    0.045     0    18.8x -> 3.2x
mapcount        1.083  2053    0.845  1542     3.8x -> 2.9x   (3fe16fc)
starray         0.208    80    0.226    80     4.2x -> 4.5x   (noise)
```

The other programs are unchanged.  make test 276; nofib
imaginary/spectral 69 pass; extensions 101/104; happy 166/166; darcs,
husk, LambdaPi, Mini-TT and cubicaltt (42/42) match.  Tried with it and
dropped: inlining the IO primitives' wrappers (`define-integrable`) and
the mutable array primitives: starray 0.21 -> 0.19 s but ioref 0.048 ->
0.058 s, both within what run-to-run noise and code layout move.

Census taken for item C1 (smaller thunks), counting closure sizes at
`delay`: LambdaPi's bench makes 40M thunks (34.6M with two free
variables, 5.7M with five), Mini-TT's 41M (13.6M with one, 27.2M with
two); about 2 GB of each run's 3.6-3.9 GB is thunks.  A one-object
struct thunk (code + free variables) is 32 bytes for one free variable,
48 for two, 64 for five, against 48, 48 and 80 now (SBCL/arm64 has no
compact instance header, so a struct is a header, a layout and its
slots, rounded to an even number of words): about 2.5% of LambdaPi's
allocation and 6% of Mini-TT's, for a closure-converting code
generator.  Not built.  GHC allocates 3.06 GB on the same LambdaPi run
(Yale 3.64 GB) but spends 0.28 s in GC to Yale's 1.6 s: SBCL's gencgc
copies the ~50 MB that survives each 214 MB nursery at roughly 0.75
GB/s.  A 400 MB nursery (`YALE_HASKELL_NURSERY_MB=400`) cuts LambdaPi's
GC to 1.1 s and its run to 2.5 s, but raises peak RSS from 1.7 to
2.2 GB; generation 1's settings change nothing.

## Case of known constructor through let and seq (2026-10-15)

State's `step`, inlined, built pairs only to take them apart: `let p =
(seed s, s) in seq p (... fst p ...)`, `seq (s, s) e`, and `let p = (let
s' = ... in seq s' ((), s')) in seq p ...`.  Three rewrites in
optimize.mumble: `seq` of a constructor with no strict fields is its
second argument (`seq-constructor`); a let-bound constructor's fields
that are calls get variables of their own when the body selects from it,
so the selection folds (`let-name-constructor-fields`); a binding
demanded at once (`let v = e in seq v b`) has a `let` or `seq` around its
value moved outside it (`let-float-strict-let`, `let-float-strict-seq`).
`bench/compare-ghc -n 3`:

```
program        before   MB     after    MB     ratio
statemonad      0.101   332    0.028   140     4.5x -> 1.3x
```

The other programs are unchanged.  make test 277; nofib
imaginary/spectral 69 pass, real/gc/shootout 36 pass (12 SKIP);
extensions 101/104; happy 166/166; optparse 100/100; darcs, husk,
LambdaPi (3.22 s), Mini-TT (3.00 s) and cubicaltt (42/42, 98.6 s) match.

## Text search, filter and string conversion loops (2026-10-15)

textproc's profile: CL `search` on strings is generic (an element access
through the array header per comparison), `T.filter` built a string
output stream per call, and the Lisp string <-> Haskell list conversions
(`haskell-string-from`, `haskell-string->string`) accessed characters
generically and called `force` out of line.  Now a `schar` loop at speed
3 (`text-find` in text-runtime.lisp, used by search, isInfixOf, count,
replace and splitOn), a filter into a preallocated text, and conversion
loops specialised to the string's representation with `force-inline`.
`bench/compare-ghc -n 3`:

```
program        before   MB     after    MB     ratio
textproc        0.426   432    0.263   430     4.2x -> 2.5x
```

Tried and dropped: making each string literal once at load time
(`load-time-value`, as GHC floats literals to CAFs): 15 MB less
allocation and no time, since most literals are `"..." ++ rest`, which
is converted per call (GHC's unpackAppendCString# is too).  make test
277; darcs, husk and optparse match.

## Reading Ints without span; length in constant stack (2026-10-16)

ioloop's profile was `read` on each line: PreludeNumeric's decimal fast
path took the digits with `span` (a pair and a copy of the digits per
number).  It now accumulates the value as it reads.  `length` was
`foldr (\x n -> 1 + n) 0`, a stack frame per element: a fused
`length (filter even [1 .. 20000000])` ran out of the 512 MB control
stack.  It is now a foldr passing the count along, as GHC's is, which
still fuses (that program: no allocation, 0.008 s).  A program that does
run out of stack now ends as GHC's does ("stack overflow", exit status
2; heap exhaustion: exit status 251) instead of with a Lisp backtrace.
`bench/compare-ghc -n 3`:

```
program        before   MB     after    MB     ratio
ioloop          0.400   876    0.286   619     3.3x -> 2.2x
```

make test 280; nofib imaginary/spectral 69 pass, real/gc/shootout
(--try-all) 40 pass; extensions 101/104; happy 166/166.

Also: the unit cache's directory name now includes a hash of the build
directory's place.  A second checkout (a git worktree) built later took
the first one's cache for an old build of its own and removed it while
nofib was running in the first, failing 12 programs with missing
`-tmp` fasls.

## One-method dictionaries inline as their method (2026-10-16)

A one-method class's dictionary is its method (a 1-tuple):
`dict-Functor-Maybe = i-Functor-Maybe-fmap`.  The method, marked
Inline, was inlined into the dictionary, which was then neither simple
nor saved in the interface; a specialised derived `traverse` in Maybe
called it with a partial application of `(:)` per element (foldable's
`MAKE-PAP`).  A top-level alias of an Inline function is now Inline
itself (`top-level-alias-of-inline?`), and the traverse becomes GHC's
code.  `bench/compare-ghc -n 3` (machine loaded; GHC's own times were
up by a third, so the ratio is the measure):

```
program        before   MB     after    MB     ratio
foldable        0.588  1199    0.546  1046     2.8x -> 1.9x
```

make test 280; nofib 69 + 40; extensions 101/104; happy 166/166;
optparse 100/100; darcs, husk, LambdaPi, Mini-TT, cubicaltt (42/42)
match.

## Float-in to if branches, fusing sum/product, int-to-double (2026-10-16)

- `let-float-into-if` (optimize.mumble): `let v = e in if c then a else
  b`, `v` not in `c` and `e` a call of at most 12 nodes, moves `v` into
  the branches (copied when both use it; one runs).  queens' generator
  built a thunk for the rest of the list for every candidate; the
  rejected ones now call it directly.
- `sum` and `product` are foldrs passing a strict accumulator, as
  `length`: they fuse with a producer (existential's `sum [area s |
  AnyShape s <- shapes]` no longer builds its list) and are strict, as
  GHC's are.
- `prim.encode-double` with exponent 0 (`fromIntegral :: Int ->
  Double`) converts a fixnum in one instruction instead of a call doing
  a generic coerce and scale-float.
- `floatToDigits` had two slips from the Report: the boundary case for
  a power of two with a non-negative exponent used `b` where GHC uses
  `b^e`, and the 3/10 estimate of the decimal exponent could be one too
  high below 1, giving a leading zero digit.  `show` on 185 Doubles and
  Floats across the range now matches GHC (35 differed).

`bench/compare-ghc -n 5` (machine loaded by other jobs; ratios):

```
program        before   MB     after    MB     ratio
queens          0.427   715    0.146   123     2.6x -> 0.8x  (GHC 116 MB)
existential     0.085   190    0.029    85     3.1x -> 1.0x
foldable        0.546  1046    0.484   969     1.9x -> 1.5x
ioloop          0.269   619    0.294   597     2.2x -> 1.7x
```

make test 283; nofib 69 + 40; extensions 101/104; happy 166/166;
optparse 100/100; darcs, husk, LambdaPi, Mini-TT and cubicaltt match.

Measured and not built: one struct per constructor arity instead of a
tagged vector, since SBCL/arm64 allocates every vector through
ALLOCATE-VECTOR-ON-HEAP (7% of mapcount's profile).  20M allocations of
six slots take 0.09-0.13 s as vectors and 0.13 s as structs: the call is
where the allocation is paid, not an extra cost.

## Mumble's CL synonyms compile as the CL functions (2026-10-16)

`define-mumble-synonym` (src/mumble/cl-support.lisp) made `mumble::vector`
and 60-odd others share the CL function's definition, but a call
compiled as a full call of the synonym, so the host's transforms never
applied: every constructor of two or more fields (`make-tagged-data`
expands to `(vector tag ...)`) was a full call of VECTOR through its
&rest list (7.8% of mapcount's profile).  A compiler macro now rewrites
a call to the CL function, as the Lucid branch did with
`def-compiler-macro`; the stream functions, which mumble also applies to
its own pretty-printer streams, keep their calls.  Interleaved A/B, best
of 5 (the machine was loaded by other jobs):

```
program        before   after
mapcount        1.006   0.945   -6.1%
textproc        0.325   0.301   -7.4%
interp          0.121   0.115   -5.0%
tree            0.352   0.343   -2.6%
nfib            0.662   0.648   -2.1%
foldable        0.457   0.454   -0.7%
bigint          0.181   0.183   +1.1%
```

LambdaPi's compile time is unchanged (3.9-4.5 s either way).  make test
283; nofib 69 + 40; extensions 101/104; happy 166/166; optparse
100/100; darcs, husk, typecheckers, cubicaltt match.  ECL: see
doc/plans/PORTABILITY.md (its build had been broken since 59a1ecb and
is fixed here).

## Startup memory: the program's stack in its own thread (2026-10-16)

Every run, hello world and `--help` included, peaked at 620-640 MB RSS
(plain SBCL: 42 MB).  `vmmap` showed 512 MB of it resident in four
128 MB regions outside the heap: the main thread's control stack
(the Makefile's STACK_MB, saved in the image), which SBCL on macOS
makes resident at startup (`sbcl --control-stack-size 512` alone peaks
at 578 MB).  A thread's stack is resident only as far as it is used
(a 512 MB thread: 44 MB shallow, 140 MB at 3M frames).  The image's
main thread now has 8 MB (IMAGE_STACK_MB), and the CLI runs the
compiler and the program in a thread with $YALE_HASKELL_STACK_MB
(default 512) MB (src/cli/cli.lisp); C-c is passed to it (the
interactive system abandons the command; otherwise the program ends
with status 130).

```
                        before     after
hello world, peak RSS   620 MB     100 MB
hello world, real time  0.06-0.08  0.02-0.03 s
```

Run times are unchanged (LambdaPi 3.20 s, Mini-TT 3.07 s; cubicaltt
42/42).  Also: a unit-cache write lock (unit-cache.mumble).  The first
harness run after this change had happy at 10 of 166 with a memory
fault in a cached unit; it did not recur, from an empty cache or
otherwise.  The likeliest cause is concurrent compilations of one unit
(make test -j had just run) leaving one compilation's interface beside
another's code, so a writer now holds a lock and others compile in core
meanwhile; 8 parallel compiles x 5 rounds from an empty cache: all
correct.  make test 283; nofib 69 + 40; extensions 101/104; happy
166/166; optparse 100/100; xmonad 107/107; darcs, husk match.

Also measured and dropped: Inline annotations on fst, snd, maybe,
either, (.), flip and the like (snd stayed a call in LambdaPi): no
change outside noise (-1% to +2%).

## Bit-packed unboxed Bool arrays; force inline in IO binds (2026-10-16)

An unboxed array (STUArray, IOUArray) whose newArray value is a Bool is
now a bit vector, one bit per element, as GHC's are; frozen, it is the
Array's vector, so `UArray` stays `Array`.  The array primitives test
which representation they have (one header check); boxed arrays are
unchanged, and only a newArray given a Bool makes bits.  Also
`prim.getres` (the result of every IO/ST bind) and strict1's general
case called the out-of-line `force`; they use `force-inline`, and
`insert-unit-value` is integrable.  `bench/compare-ghc -n 3` (the
machine's load rose between the runs, so ratios):

```
program        before   MB     after    MB     ratio
starray         0.209    80    0.217     1     4.2x -> 3.5x
ioref           0.048     0    0.035     0     2.9x -> 2.0x
mapcount        0.815  1542    0.828  1542     2.4x -> 2.1x
foldable        0.404   969    0.426   969     1.7x -> 1.5x
textproc        0.259   417    0.243   417     2.1x -> 1.9x
```

make test 284; nofib 69 + 40; extensions 101/104; happy 166/166;
optparse 100/100; xmonad 107/107; darcs, husk, typecheckers, cubicaltt
match.

### What the next Phase C passes would find (counted 2026-10-16)

Compiled with tracing: LambdaPi, cubicaltt, happy and the bench
programs, with every library module they use.
- Case-of-case join points: `let-case-of-case` declined for size 7
  times in all of it (bodies of 64-104 nodes against its 60).
- Absence: 715 calls pass a non-trivial argument a same-module callee
  never uses, almost all dictionaries to class defaults and selectors
  (default-compare, sel-Functor/fmap, default-showList) in code that
  runs rarely.
- CPR: same-module calls of functions returning a single-constructor
  product are dictionary constructors (1,000+ of 1,129) and a few cold
  library functions (mapAccumL 11, Data.Map's deleteFindMin/Max 7 each,
  splitAt 2); none on a hot path of these programs.

## GHC's allocation beside Yale's; inlined array and IO wrappers (2026-10-31)

`bench/compare-ghc` now also reports GHC -O2's allocation (`+RTS -t`,
bytes allocated) next to Yale's (bytes consed by `main`).  Two changes:
the mutable array primitives (`prim.read-mut-arr`, `prim.write-mut-arr`)
are inline, and so are the wrappers generated for interface primitives
that drop the IO state token (backend/interface-codegen.mumble), which
every `readArray`/`writeArray` went through as a full call: starray
0.178 s -> 0.135 s.  Commit f2cdefe, SBCL 2.6.9, GHC 9.14.1, Apple M4,
`bench/compare-ghc -n 3` (the machine had other load):

```
program          Yale    Yale MB  GHC -O0  GHC -O2   GHC MB    ratio  check
bigint          0.108        559    0.058    0.053      556     2.0x  ok
integrate       0.014         51    0.300    0.096      116     0.1x  ok
interp          0.080        176    0.223    0.046      192     1.8x  ok
ioloop          0.179        658    0.118    0.109     1272     1.6x  ok
loop            0.179          0   13.017    0.190        0     0.9x  ok
nfib            0.503          0    5.146    0.259        0     1.9x  ok
queens          0.116        124    1.764    0.142      116     0.8x  ok
sieve           0.036        131    0.044    0.016      181     2.2x  ok
tree            0.189        580    0.299    0.183      446     1.0x  ok
wheel           0.005         10    0.050    0.009       11     0.6x  ok
existential     0.020         85    0.058    0.021       48     1.0x  ok
foldable        0.313       1122    0.526    0.206      780     1.5x  ok
ioref           0.027          0    0.424    0.013      107     2.0x  ok
mapcount        0.472       1967    0.341    0.273      794     1.7x  ok
starray         0.135          1    2.514    0.047        1     2.9x  ok
statemonad      0.116        314    0.581    0.021       71     5.6x  ok
textproc        0.189        494    0.139    0.093      697     2.0x  ok
```

Geometric means: time 1.39x GHC -O2, allocation 1.10x (the 14 programs
that allocate).  statemonad measured 0.038 s (1.8x) at the start of the
day and 0.06-0.11 s later with the same allocation: its profile is
80% `munmap`, `bzero` and lock waits, the garbage collector's work with
the OS, so its time follows the machine's state more than the code.
Allocation is furthest from GHC's in statemonad (4.4x) and mapcount
(2.5x; its Ord Int comparisons inside Data.Map are dictionary calls,
section "Modern-Haskell benchmarks" above).  In statemonad, `loop n =
step >> loop (n - 1)` compiles to a one-argument function that returns
a new state closure, with a thunk for `loop (n - 1)`, at every step
(`compile --emit lisp`); GHC's arity analysis makes it a function of
`n` and the state.  Eta-expanding a function whose every branch is a
lambda, through the State newtype, is the next step for it
(doc/plans/GHC-OPTIMIZATIONS.md).

## Arity raising (2026-11-01)

A recursive function that returns a lambda in every branch, after
bindings that do nothing but call itself with its present arguments,
now takes the lambda's argument too (backend/optimize.mumble's
optimize-binding-value; GHC's arity analysis assumes the same of a
function's own calls).  `loop n = step >> loop (n - 1)` in State was a
function of `n` returning a new closure, with a thunk for `loop (n -
1)`, at every step; it is now a loop over `n` and the state.  The pass
is the optimizer `arity`, so `--optimizers -arity` shows the
difference.  `bench/modern/arity.hs` has four such loops (State with
`>>`, State over a list, a Reader-like newtype, continuation-passing
style).  Three runs each, run time of `main`, same session:

```
                     arity on                 --optimizers -arity
arity.hs        0.089-0.106 s,   64 MB    0.249-0.462 s, 1008 MB
statemonad.hs   0.098-0.134 s,  154 MB    0.110-0.114 s,  314 MB
```

statemonad's time is mostly garbage collection either way (its step
still builds a new state record and a result pair); its allocation
halves.  tests/haskell98/language/arity-raising.hs checks that a
function with a branch returning something other than a lambda is left
alone, so a shared partial application keeps its work shared.

## Baseline over nofib; work kept shared, loops for folds, the nursery (YHS-6.1, 2026-12-29)

All of GHC's nofib that both compilers run, with `bench/compare-nofib` (new):
99 programs of its imaginary, spectral, real and gc suites, each with its
normal input, or its fast one where GHC needs no time or Yale more than 20 s.
Linux x86-64, 4 cores, SBCL 2.6.10, GHC 9.4.7; one run each, CPU time; `main`
only for Yale, the whole process for GHC.  Before is `ng` at 3101cde.

```
geometric mean, Yale / GHC -O2:   3.9 before, 3.1 after (the 76 programs with the same
                                  input that take GHC 0.02 s or more); 3.0 after over all 93
                Yale / GHC -O0:   1.0 after
compiling all of them:            Yale 48 s, GHC -O0 54 s, GHC -O2 101 s
garbage collection, 77 programs:  37.5 s before, 9.3 s after (run time 209 s, 149 s)
```

What changed, by how much each gives:

- **Work that the optimizer repeated.**  Four rewrites moved a computation
  into a loop or a function, to be done at each step or call: a list
  comprehension's bound (`[0 .. length xs - 1]`: the variable's lambda depth
  was one pass old), a table bound outside the function that searches it (a
  foldr/build producer counted as a value), the invariant arguments of a local
  loop, and the arguments of a partial application (`map (find (table n)) xs`
  built the table for each element).  `language/sharing-kept` counts the
  evaluations.
- **Folds that return functions are loops** (`backend/call-arity.mumble`, the
  optimizer `arity`).  `sum`, `length` and `foldl` over a filter or a nested
  comprehension made a closure and a thunk at each element; they are loops
  with an accumulator now, as by GHC's call arity.
- **Ix's tuple instances** are ordinary code, inlined, for two to five
  components (pic).
- **The garbage collector keeps what survives in the nursery** until more
  comes to survive.  SBCL promotes all of generation 0 at every second
  collection.  The cell a program had reached in a lazy list was promoted
  with it, soon was garbage in generation 1, and kept all of the list made
  since: `length [1 .. 20000000]` held 550 MB, now 36.  Stale words on the
  stack kept lists the same way; a thunk's evaluation clears the few below it.
  (`YALE_HASKELL_GC_AGING=0` is SBCL's own way.)
- **-I and -D compiled the library again** for each program with its own.

| program | before (s) | after (s) | before MB | after MB | GHC -O0 (s) | GHC -O2 (s) |
|---|---|---|---|---|---|---|
| real/pic | 2.95 | 0.35 | 7356 | 696 | 1.08 | 0.13 |
| spectral/simple | 1.66 | 0.26 | 4388 | 451 | 0.74 | 0.08 |
| real/linear | 14.94 | 3.06 | 38784 | 7376 | 3.17 | 1.22 |
| spectral/multiplier | 8.70 | 2.29 | 4658 | 4658 | 1.53 | 0.72 |
| real/scs | 8.54 | 2.50 | 22314 | 6841 | 2.23 | 0.63 |
| spectral/cryptarithm1 | 6.07 | 2.04 | 6227 | 6227 | 3.77 | 0.61 |
| imaginary/exp3_8 | 8.04 | 2.79 | 4650 | 4650 | 0.81 | 1.01 |
| spectral/atom | 3.12 | 1.18 | 2619 | 2618 | 0.94 | 0.68 |
| imaginary/x2n1 | 8.28 | 3.50 | 23810 | 13699 | 24.52 | 1.60 |
| spectral/ansi | 5.96 | 2.92 | 7406 | 9247 | 0.58 | 0.60 |
| gc/circsim | 5.09 | 3.45 | 5585 | 5562 | 2.29 | 1.17 |
| spectral/cryptarithm2 | 5.17 | 5.12 | 13766 | 13768 | 4.46 | 0.62 |
| real/parser | 3.16 | 3.02 | 8296 | 8295 | 1.37 | 0.60 |
| spectral/boyer | 3.16 | 3.14 | 9572 | 9572 | 1.37 | 0.87 |
| real/symalg | 3.50 | 3.54 | 311 | 316 | 0.94 | 0.90 |
| real/reptile | 1.64 | 1.61 | 2429 | 2424 | 1.64 | 0.89 |

(exp3_8, cryptarithm1 and multiplier were mostly the garbage collector.)
What is slowest now:

| program | Yale (s) | GHC -O0 (s) | GHC -O2 (s) | ratio | why |
|---|---|---|---|---|---|
| spectral/mandel2 | 0.71 | 2.21 | 0.005 | 157x | full laziness |
| real/fulsom | 14.67 | 16.00 | 0.376 | 39x | full laziness and strictness |
| real/bspt | 3.27 | 3.37 | 0.094 | 35x | full laziness |
| spectral/hartel/parstof | 2.02 | 0.48 | 0.092 | 22x | not known |
| imaginary/kahan | 1.53 | 5.32 | 0.101 | 15x | a Double boxed at each step of a loop in ST |
| spectral/mandel | 0.61 | 0.36 | 0.061 | 10x | boxed Doubles |
| imaginary/integrate | 0.49 | 0.45 | 0.058 | 8x | boxed Doubles |
| spectral/lambda | 6.63 | 5.62 | 0.768 | 9x | full laziness, in part |
| spectral/cryptarithm2 | 5.12 | 4.46 | 0.625 | 8x | rewrite rules (StateT over lists) |
| spectral/fish | 0.51 | 0.19 | 0.070 | 7x | `++` |

(Where it says why, GHC without that optimization is as slow or allocates as
much.)  `bench/compare-ghc -n 3`, the same day, the best of three:

| program | before (s) | after (s) | before MB | after MB | GHC -O2 (s) | after / GHC |
|---|---|---|---|---|---|---|
| bigint | 0.360 | 0.418 | 552 | 552 | 0.168 | 2.5x |
| integrate | 0.037 | 0.037 | 51 | 51 | 0.234 | 0.2x |
| interp | 0.200 | 0.203 | 176 | 176 | 0.064 | 3.2x |
| ioloop | 0.424 | 0.348 | 629 | 629 | 0.192 | 1.8x |
| loop | 0.261 | 0.268 | 0 | 0 | 0.273 | 1.0x |
| nfib | 0.811 | 0.829 | 0 | 0 | 0.548 | 1.5x |
| queens | 0.248 | 0.246 | 123 | 123 | 0.217 | 1.1x |
| sieve | 0.123 | 0.120 | 131 | 131 | 0.029 | 4.1x |
| tree | 0.727 | 0.485 | 580 | 589 | 0.343 | 1.4x |
| wheel | 0.012 | 0.013 | 10 | 10 | 0.013 | 1.0x |
| arity | 0.026 | 0.037 | 75 | 75 | 0.022 | 1.7x |
| existential | 0.059 | 0.037 | 86 | 86 | 0.049 | 0.8x |
| foldable | 0.864 | 0.876 | 1124 | 1124 | 0.528 | 1.7x |
| ioref | 0.037 | 0.037 | 0 | 0 | 0.020 | 1.8x |
| mapcount | 1.103 | 0.953 | 1740 | 1708 | 0.662 | 1.4x |
| starray | 0.220 | 0.211 | 1 | 5 | 0.063 | 3.3x |
| statemonad | 0.040 | 0.041 | 165 | 165 | 0.027 | 1.5x |
| textproc | 0.266 | 0.247 | 432 | 419 | 0.144 | 1.7x |

Slower: bigint, by 0.06 s.  Its numbers live for a while and are now copied in
the nursery twice.  ansi allocates 25% more: what its continuations do is made
ready outside them, once, where some of it is never used.

## Full laziness (YHS-6.5, 2026-12-29)

What a function computes from nothing of its own is computed once, outside it
(`backend/float-out.mumble`, the optimizer `float`): GHC's `-ffull-laziness`.
The pass runs once, after foldr/build fusion.  The same build with the pass on
and with `--optimizers -float`, one run of each of nofib's 99 programs, the
same day on the same machine:

```
geometric mean, Yale / GHC -O2:   3.07 off, 2.77 on (91 programs that take GHC 0.02 s or more)
```

| program | off (s) | on (s) | off MB | on MB | GHC -O2 (s) |
|---|---|---|---|---|---|
| spectral/hartel/solid | 6.59 | 2.56 | 12946 | 6227 | 0.93 |
| spectral/boyer2 | 5.82 | 2.59 | 18487 | 2777 | 0.82 |
| real/hpg | 3.23 | 2.00 | 5928 | 4600 | 0.77 |
| spectral/last-piece | 1.45 | 1.00 | 2486 | 913 | 0.27 |
| spectral/fft2 | 2.42 | 1.84 | 3606 | 2538 | 1.05 |
| spectral/expert | 2.25 | 1.77 | 4038 | 2544 | 0.74 |
| real/prolog | 1.90 | 1.61 | 5549 | 3708 | 0.72 |
| real/lift | 2.39 | 1.81 | 5426 | 4222 | 0.73 |
| real/gg | 1.82 | 1.55 | 2787 | 2228 | 0.68 |
| spectral/eliza | 2.71 | 2.15 | 6808 | 6273 | 0.81 |
| spectral/cichelli | 1.53 | 1.37 | 3021 | 2703 | 0.88 |
| gc/circsim | 3.38 | 3.48 | 5562 | 5594 | 1.17 |
| gc/power | 6.41 | 6.58 | 10327 | 10328 | 1.20 |

bspt's normal input takes 0.02 s, from 3.3 s for its small one (GHC: 0.09 s for
the small one); gen_regexps' 5.2 s, from 21 s.  Nothing is more than 9% slower,
and no program holds more than 35 MB more.

The first version moved whatever it could, as GHC does.  mate then allocated
66% more and a program of parser continuations (ansi) twice as much: thunks
were made ready at each call of a function for branches not taken.  So an
expression leaves a loop only from where the loop goes on, a function that is
an argument only when every call needs it, and a function that is another's
result (`\ s -> ...`, State's) not at all; what depends on nothing still goes to
the top level.

Whole numbers written for a Double or Float (`0`, `2`) are constants now, not
`primEncodeDouble 2 0` at each use.

Still slow, and not for this reason: mandel2 (0.7 s; GHC finds that the whole
picture is computed again and does it once), fulsom, parstof, lambda.

## Compile time, and interfaces as data (YHS-3.6, 2026-12-29)

`bench/compile-time`: CPU seconds until a program that only imports the named
libraries has run, with an empty unit cache (`first`), and again (`next`).
See the script for the imports and columns.  SBCL 2.6.10, three jobs on four
cores, both builds in one session.

Before:

```
imports        first  modules   front    code   iface    next
none            4.06        8    0.11    1.32    2.51    0.06
lists           5.52       19    0.13    1.72    3.52    0.09
containers     66.27      135    1.65   19.21   43.33    1.16
monads         23.53       79    0.56    6.76   15.69    0.45
text           36.37       96    0.77    8.77   25.89    0.64
arrays          9.80       28    0.23    3.02    6.25    0.26
system         58.41      169    1.40   14.94   40.34    1.07
```

Two thirds of the time went into compiling the *interface* files: code that
builds a module's types and definitions when it is loaded, once.  They hold
that code as a constant now, and a small interpreter runs it
(`csys/interface-data.mumble`).  After:

```
imports        first  modules   front    code   iface    next
none            1.82        8    0.11    1.43    0.14    0.05
lists           2.36       19    0.14    1.82    0.23    0.08
containers     27.07      135    2.08   20.45    2.37    0.99
monads          9.06       79    0.54    6.90    1.02    0.38
text           12.34       96    0.79    9.05    1.44    0.51
arrays          4.11       28    0.23    3.18    0.39    0.18
system         21.78      169    1.51   15.87    2.32    0.80

slowest modules
   3.70  Data/Sequence/Internal.hu
   2.05  GHC/Generics.hu
   1.92  Data/IntMap/Internal.hu
   1.37  Data/Map/Internal.hu
   1.03  Foreign/C/Types.hu
```

A first compile takes 0.37 to 0.45 of the time, a start from the cache 0.75 to
0.95, and the cache about half the space.  What is left is SBCL's
compiler on the generated code (`YALE_HASKELL_PROFILE=compile`: a flat profile,
17% in its constraint and type passes), so the way on is less code, not a
faster phase of ours.  `make warm` compiles the common modules ahead of time.

## Functions called once, arities of groups, words and gcd (YHS-6.6 to 6.9, 2026-12-29)

The `once` pass (6.6), 64-bit arithmetic in the sized types (6.7), arities of
functions defined together and coercions the optimizer sees through (6.8), and
the host's `gcd` (6.9).  The build before 6.6 and the one after 6.8, one run of
each of nofib's 99 programs, side by side on the same machine (so both are
slower than when run alone):

```
geometric mean, after / before:   0.97 (96 programs)
```

| program | before (s) | after (s) | before MB | after MB | GHC -O2 (s) |
|---|---|---|---|---|---|
| real/fulsom | 16.34 | 2.44 | 44427 | 4633 | 0.38 |
| spectral/lambda | 8.40 | 3.11 | 18274 | 6767 | 0.77 |
| imaginary/kahan | 2.21 | 0.93 | 3804 | 1670 | 0.10 |
| gc/power (6.9, run alone) | 7.18 | 3.92 | 10324 | 3094 | 1.20 |
| spectral/power (6.9, run alone) | 0.43 | 0.25 | 792 | 511 | |
| gc/constraints (run alone) | 1.24 | 2.63 | 3309 | 2902 | 0.50 |

Four other programs that looked slower (listcopy, pic, simple, bernouilli) take
the same time as before when run alone.  gc/constraints does take twice the
time: with the function that makes the search tree inlined, full laziness
finds that five searches walk the same tree and keeps it, 200 MB of it, so the
time goes into garbage collection.  GHC's program also holds 43 MB.  Without
`once`, or without `float`, it takes 1.4 s.

Loops over sized types, before 6.7 and after it: xorshift on Word64 about 8
times faster, murmur's hash on Word32 about 3 times.

## Double's methods, and the list monad (YHS-6.10, 2026-12-29)

SBCL 2.6.10, the same machine; each program run alone, before (the branch of
YHS-6.9) and after:

| program | before (s) | after (s) |
|---|---|---|
| spectral/mandel | 0.50 | 0.095 |
| imaginary/integrate | 0.48 | 0.21 |
| spectral/cryptarithm2 | 5.13 | 3.05 |
| spectral/cryptarithm1 | 4.1 | 2.2 |
| real/fulsom | 2.44 | 1.82 |
| spectral/lambda | 3.1 | 2.9 |
| `round`, `truncate`, `floor` over Doubles (micro-benchmark) | 1.3 | 0.46 |

mandel and integrate gain from `truncate`, `isNaN` and `x^2` as the host's own
arithmetic, the two cryptarithms from the list monad's `>>=` in loops.

A higher floor for the optimizer's growth check (40,000 nodes for 10,000) was
tried for arith011, which stops after its second pass: 1.5 to 1.9 s for 1.0 to
1.4 with compiling, so it was not kept.

## Show, Word to Double, and cheap expressions early (YHS-6.11, 2026-12-29)

SBCL 2.6.10, the same machine; nofib's imaginary and spectral programs, one
at a time, before (YHS-6.10) and after; the last column is GHC 9.4.7 -O2:

| program | before (s) | after (s) | GHC (s) | allocated (MB) |
|---|---|---|---|---|
| imaginary/kahan | 0.87 | 0.32 | 0.10 | 1,670 to 480 |
| spectral/fish | 0.45 | 0.24 | 0.07 | 1,206 to 700 |
| spectral/calendar | 2.71 | 2.02 | 0.75 | 5,999 to 5,881 |
| spectral/awards | 0.25 | 0.20 | 0.09 | 562 to 522 |

The 66 programs that run for 0.05 s or more take 0.94 of the time (geometric
mean), and the 62 that can be compared 2.18 times GHC's, from 2.33.

## Small functions inlined more (YHS-6.12, 2026-12-29)

The same machine and programs, before (YHS-6.11) and after, one run each; the
last column is GHC 9.4.7 -O2:

| program | before (s) | after (s) | GHC (s) | allocated (MB) |
|---|---|---|---|---|
| spectral/ansi | 2.53 | 1.47 | 0.60 | 10,630 to 6,472 |
| spectral/mandel2 | 0.61 | 0.32 | 0.00 | 1,859 to 394 |
| spectral/rewrite | 3.47 | 2.81 | 0.64 | 9,904 to 8,276 |
| spectral/cse | 2.89 | 2.33 | 0.69 | 8,549 to 6,660 |
| spectral/lambda | 2.19 | 1.95 | 0.77 | 6,771 to 5,787 |
| spectral/hartel/sched | 3.88 | 4.25 | 0.84 | 11,554 to 13,181 |

The others with the same allocation differ by up to a tenth either way, and as
much between two runs. The 66 programs together take 0.98 of the time, and
compile in 61 s for 57. sched, code that a compiler wrote, is the one that
loses: its lazy selections, inlined, make bigger thunks.

nofib's sorting took 3.6 s for 2.1 until two things were mended that kept
`sort` functions from being specialized at `Ord [Char]` in another module
(notes/YHS-6.12.md); it is where it was.

## Values bound where they are used, and known tests (YHS-6.13, 2026-12-30)

The memory that a program allocates, before (YHS-6.12) and after:

| program | before (MB) | after (MB) |
|---|---|---|
| spectral/hartel/sched | 13,181 | 7,055 |
| spectral/mandel2 | 394 | 209 |
| spectral/hartel/parstof | 4,915 | 4,180 |
| spectral/cse | 6,660 | 5,882 |
| spectral/para | 659 | 618 |
| spectral/eliza | 5,489 | 5,215 |

sched, with its compiling, takes 3.5 s for 5.0, the two run in turn. Times of
the others are not given: the machine was restarted between the two full runs,
and is slower since for programs whose code is the same (exp3_8 1.5 s, then 3.1).

Over the 65 programs the memory allocated is 0.973 of what it was (geometric
mean), and none allocates more than 2% more. bernouilli, wheel-sieve1,
cryptarithm1, atom and sorting, which a first version made worse (it put a
cheap field selection into a thunk, which then held the whole value), take what
they took, run in turn. Compiling happy takes 11.4 s for 11.0.

## Byte strings from lists (YHS-3.28, 2026-12-30)

`pack` and `unpack` of strict and lazy ByteStrings, 3 million bytes there and
back by each: 1.81 s to 0.29 s, 2,916 MB allocated to 520 (GHC -O2: 0.32 s).
The Bluespec compiler, compiled by Yale Haskell, compiles its 4,900-line
Prelude in 2.7 s of processor time for 3.1.

## compare looks at each part once (YHS-6.14, 2026-12-30)

nofib's programs do not change: the memory allocated is the same to 0.01%, and
the time within what two runs differ by.  Two inputs of the Bluespec compiler,
compiled by Yale Haskell, whose keys are deep trees with a `compare` made by
hand:

| input | before | after |
|---|---|---|
| bsc.bsc_examples/Misc.bs | 8 min | 1.2 s |
| bsc.bsc_examples/trafficlight/TL8.bs | more than 90 s | 0.8 s |
| bsc.bsv_examples/MacTestBench, mkTbEnv | more than 90 s | 11 s |

## mask without a handler (YHS-1.16, 2026-12-30)

`mask`, and so `modifyMVar_`, `bracket` and `withMVar`, no longer sets up a
handler to put the masking state back.  Four threads that fill maps, then
`modifyMVar_` 200,000 times: 2.09 s before, 1.27 s after (three rounds in turn).
Two threads that only evaluate lazy values: 0.98 and 1.01 s, within the spread.
