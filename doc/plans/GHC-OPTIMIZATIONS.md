# GHC's optimisations, and where each goes in Yale Haskell

Status: reference and plan (2026-10-10).  For each optimisation GHC
performs, from the desugarer to the runtime, this gives what it does,
what Yale Haskell already has that does the same job (with the file),
and where it would go in Yale's pipeline.  The last section orders the
missing ones by expected value, measured against `bench/compare-ghc`
(bench/RESULTS.md).

GHC references: the GHC User's Guide, "Optimisation (code
improvement)" (the `-f` flags named below); `GHC.Core.Opt.Pipeline`
(`getCoreToDo`, which lists the Core-to-Core passes and their order);
and the papers named for each pass.

## 1. The two pipelines side by side

GHC (at `-O`/`-O2`):

```
parse  rename  typecheck  desugar ──► Core
Core-to-Core:  simplify ⇄ { specialise, float-out, float-in, call-arity,
               demand analysis + worker/wrapper, CPR, CSE, liberate-case,
               SpecConstr, exitification, late specialise / late demand }
CorePrep (ANF, saturation) ──► STG
STG:  unarise, STG CSE, late lambda lifting, tag inference
STG ──► Cmm:  closure layout, pointer tagging, let-no-escape as jumps
Cmm:  sinking, common-block elimination, control-flow shortcutting,
      block layout, proc points, stack layout
NCG or LLVM:  instruction selection, register allocation
RTS:  generational copying GC, selector-thunk elimination, eager/lazy
      blackholing, static INTLIKE/CHARLIKE closures
```

Yale Haskell (`compile-modules`, `src/compiler/top/phases.mumble`):

```
parse  import-export  type-decls  scope  depend  type  cfn  depend2
ast-to-flic ──► FLIC
optimize  (src/compiler/backend/optimize.mumble: up to 15 iterations
          of one rewrite walk, with foldr/build at fixed iterations)
strictness (backend/strictness.mumble: Consel's fixpoint analysis)
          + box analysis (backend/box.mumble: boxed or not, delay or
          compute eagerly)
grin-lower ──► LGRIN  (src/compiler/grin/grin-lower.mumble: eval and
          delay explicit, case from test chains)
grin-opt  (grin/grin-opt.mumble: fold, speculate, inline-eval,
          self-local, rep-types, ftype)
grin-emit ──► Common Lisp ──► SBCL's compiler (its own constraint
          propagation, register allocation, tail calls)
runtime:  src/runtime (thunks with blackholing, eval/apply), SBCL's
          generational GC
```

The correspondence:

| GHC stage | Yale stage | Notes |
|---|---|---|
| desugarer (pattern matching) | cfn (`cfn/pattern.mumble`) | |
| Core | FLIC | Both are small lambda languages.  FLIC has `case-block`/`return-from` where Core has `case` with join points. |
| simplifier | optimize | |
| demand analysis | strictness + box | |
| CorePrep, STG | grin-lower, LGRIN | |
| Cmm, NCG | grin-emit, then SBCL | |
| RTS | src/runtime + SBCL's runtime | |

## 2. The catalogue

Status key:

- **have:** Yale does this (partly or fully).
- **partial:** a narrower form exists.
- **missing**
- **n/a:** SBCL or the Lisp runtime does it, or it does not apply.

"Place" names the Yale phase and file where the work belongs.

### 2.1 Desugaring and type-directed

| GHC | What it does | Yale status | Place |
|---|---|---|---|
| Pattern-match compilation (`GHC.HsToCore.Match`) | Decision trees for overlapping equations | **have**: cfn builds `case-block`s.  The optimizer removes redundant constructor tests (`case-block-discard-redundant-test`) and turns blocks into `if` (`case-block-to-if`), and P3 recovers CL `case` | cfn, optimize, grin-lower |
| Overloaded literals at known types | `fromInteger 3 :: Int` becomes the literal | **have**: `integer-to-int-constant-fold`, `int-to-integer-*`, `rational-to-*` (`magic-optimize-function`) | optimize |
| Defaulting, dictionary construction | `Num a` resolved to `Int` at compile time | **have** (the type checker) | type |
| `-fdicts-cheap`, `-fdicts-strict` | Treat dictionaries as cheap (eta-expand through them) and strict | **have** (strict): every dictionary parameter is `var-force-strict?` (`dictionary-conversion/definition` in type/dictionary.mumble, existential and rank-N dictionary variables too), which strictness honours (`munge-strictness-terms`).  Dictionary *arguments* are still delayed when they are applications of dictionary functions | type, strictness |

### 2.2 The simplifier (GHC's workhorse)

GHC's simplifier runs repeatedly, in phases 2, 1, 0, between the other
passes.  Yale's `optimize` is the same kind of iterated rewrite walk;
Loosemore's 1993 note, *Secrets of the Yale Haskell Optimizer
Revealed* (doc/optimizer/optimizer.dvi), describes it.

| GHC | What it does | Yale status | Place |
|---|---|---|---|
| Inlining with unfoldings; `INLINE`/`NOINLINE` | Copy small or annotated definitions to call sites, across modules via interface unfoldings | **have**: `ref-inline`, `ref-inline-single-ref`, `{-# f :: Inline #-}`, and interfaces save simple and inline values (`do-dump-var`).  **Missing:** a size-based heuristic for non-annotated functions (GHC's "unfolding discount" weighing argument shapes), so the libraries need explicit `Inline` (as this round added for IORef, State, MArray) | optimize: `can-inline?`, `optimize-flic-ref-aux` |
| Inlining what is used once (`preInlineUnconditionally`), dropping dead code | A local binding or an unexported function with one use goes there, whatever its size | **have**: local ones by `ref-inline-single-ref`; a module's own functions since 2026-12-29 by `backend/usage.mumble` (the optimizer `once`), up to 200 FLIC nodes, not into an exported function small enough to be inlined elsewhere | optimize |
| `INLINABLE` | Keep the unfolding for specialization without forcing inlining | **have** (2026-10-11), automatic: interfaces keep the value of every overloaded function up to 400 FLIC nodes (`specializable-value?`), like `-fexpose-all-unfoldings` limited to overloaded code | interface dump; see SPECIALIZE.md |
| Phase control (`INLINE [1]`, rule phases) | Order inlining relative to rewrite rules | **partial**: foldr and build inline at fixed iterations (`*optimize-foldr-iteration*`, `*optimize-build-iteration*`) | optimize |
| Beta reduction | `(\x -> e) a` becomes `let x = a in e` | **have**: `app-lambda-to-let` | optimize |
| Case of known constructor | `case C a of C x -> e` becomes `e[a/x]` | **have**: `sel-fold-app`, `sel-fold-var`, `is-constructor-fold`, and `con-number-fold`.  Since 2026-10-15 also for a let-bound constructor whose fields are calls (`let-name-constructor-fields` gives each such field a variable when the body selects from it), `seq` of a constructor with no strict fields (`seq-constructor`), and a binding demanded at once whose value is a `let` or a `seq` (`let-float-strict-let`, `let-float-strict-seq`, which move them outside it).  State's pairs then vanish: statemonad 0.10 s / 332 MB -> 0.023 s / 140 MB | optimize |
| Case of case | Push an outer case into the branches of an inner one, with join points for the outer branches | **partial** (2026-10-11): `let v = if c then K… else … in if is-constructor/K v …` with a body of at most 60 nodes copies the body into both branches (`let-case-of-case`), so the test and the selections fold where the branch is a known constructor.  It turns a derived `traverse` in `Maybe` into GHC's code (no partial application of the constructor).  No join points, so larger bodies are left alone; `case-block` tests are not handled.  `YALE_HASKELL_NO_CASE_OF_CASE=1` turns it off | optimize: `optimize-flic-let-rewrite` |
| Binder swap, case merging (`-fcase-merge`), case folding (`-fcase-folding`) | Clean up nested cases on the same scrutinee | **partial**: redundant and duplicate test removal in `case-block` | optimize |
| Let floating (local) | Move `let` out of applications and into `case` branches | **have** (outward): `app-hoist-let`, `case-block-hoist-let`, `let-hoist-lambda`, `foldr-hoist-let` | optimize |
| Eta expansion (`-fdo-lambda-eta-expansion`) and arity analysis | Give a function its full arity, so calls are saturated | **partial**: `app-make-saturated`, `lambda-compress`, `if-hoist-lambda`, and since 2026-10-10 `seq-hoist-lambda`: eta through a bang pattern.  Since 2026-11-01 arity raising (`optimize-binding-value`, optimizer `arity`): a function returning a lambda in every branch, after bindings that do no work but its own call with its present arguments (a partial application once raised, GHC's fixpoint assumption), takes the lambda's argument: State/Reader/CPS loops allocate no closure and no thunk per step (bench/modern/arity: 1008 MB -> 64 MB; statemonad 314 MB -> 154 MB) | optimize |
| The "state hack" | Treat `State# RealWorld` lambdas as one-shot, so eta expansion through `IO` is free | **have** (2026-10-15): a lambda whose parameter is passed where a known function's type has `SystemState` is one-shot, and let-hoist-lambda moves any binding into it (`state-lambda?`); also `if-hoist-lambda`/`seq-hoist-lambda` for IO and ST loops | optimize |
| Eta reduction | `\x -> f x` becomes `f` | **partial** (2026-10-11): an argument abstracting over a dictionary, `\d x… -> g d x…`, becomes `g` (`eta-reduce-dictionary-lambdas`); a constrained rank-N argument passed on arrives as one.  General eta reduction is left out: it changes a binding's arity, which Yale's saturated calls depend on, and `seq` can tell the difference | optimize |
| Instances for tuples as ordinary code (base's `Eq (a, b)` … up to 15-tuples) | Tuple comparisons are derived-instance code the simplifier specializes and inlines | **have** (2026-10-12) for 2- to 7-tuples (`Eq`, `Ord`, in the Haskell 98 Prelude's PreludeCore.hs); larger tuples keep the generic instances built at run time (`tupleEqDict`).  Before, every tuple comparison built a dictionary vector at run time and went through a generic loop: cubicaltt's environment equality was 74% of its profile, and category.ctt went from 19.0 s to 6.1 s (GHC 4.6 s), univprop from 81.6 s to 31 s (GHC 27.8 s) | Prelude source |
| Known-call saturation of class-method selectors (ClassOp rules) | `op dict` at a known instance becomes the instance's method | **have**: `app-fold-selector` (constant dictionary) and, since 2026-10-10, `app-fold-selector-dictionary-fn` (an instance with a context applied to dictionaries) | optimize |
| Constant folding (`GHC.Core.Opt.ConstantFold`, `-fnum-constant-folding`) | Arithmetic on literals, `x + 0`, comparisons | **partial**: numeric conversions and negation (`magic-optimize-function`), `if-fold`.  Int arithmetic on literals is left to SBCL, which folds it after emission.  GRIN folds `encode-double` | optimize; grin-opt `fold` |
| RULES (user rewrite rules) | `{-# RULES "map/map" … #-}` | **partial**: foldr/build fusion only (`optimize-foldr`, `optimize-build`).  The rules are hard-wired, as are `foldr (:) z l` = `primAppend l z` and the other `foldr-*` identities | optimize, plus a `Rule` annotation (annotation-parser) to make it general |
| Occurrence analysis, dead-code elimination | Count uses; drop unused bindings; find loop breakers | **have**: `var-referenced`, `let-remove-unused-binding`, `case-block-dead-code`.  The comment notes that unused *recursive* bindings are not detected | optimize |
| Simplifier ticks / fuel | Bound the work | **have**: `*max-optimize-iterations*` (5, or 15 with foldr), `record-hack` counts | optimize |

### 2.3 Core-to-Core passes besides the simplifier

| GHC | What it does | Yale status | Place |
|---|---|---|---|
| **Specialise** (`-fspecialise`, `-fcross-module-specialise`, `SPECIALISE`) | Copy an overloaded function for the dictionaries it is called with, recursion included | **have** (2026-10-11): automatic, within and across modules, with a memo table closing over recursion; no `SPECIALISE` pragma.  mapcount 3.6× → 2.2×, statemonad 6.3× → 4.1× | inside optimize: `try-to-specialize`; **doc/plans/SPECIALIZE.md** |
| Full laziness / float out (`-ffull-laziness`) | Float `let`s out of lambdas so they are computed once (to the top level as CAFs) | **have** (2026-12-29): `backend/float-out.mumble`, the optimizer `float`, for expressions that do work; structured constants go to the top level as before.  It can cost space, as in GHC (`-fno-full-laziness`), so it is more careful than GHC's: see the file's header | optimize (a separate walk after foldr/build fusion) |
| Float in (`-ffloat-in`) | Move a `let` into the only branch that uses it, so it is not allocated on the other paths | **partial** (2026-10-16): `let-float-into-if` moves a non-recursive let whose value is a call of at most 12 nodes into the branches of the `if` that is its body, when the test does not use it, copying it when both branches do (only one runs).  A branch using it once in tail position then calls it directly instead of building a thunk: queens 715 -> 123 MB (GHC 116 MB), 2.6x -> 0.8x.  `case-block` branches and larger bindings are not handled by it.  **have** (2026-12-30): `backend/float-in.mumble` moves every binding to the smallest expression with all its uses, never into a lambda and without copying; what is cheap stays out of thunks | float-in; optimize: `optimize-flic-let-rewrite` |
| Static argument transformation (`-fstatic-argument-transformation`) | A recursive function's unchanging argument becomes a free variable of a local loop | **have** (Yale did this in 1993): invariant-argument removal (`let-hoist-invariant-args`, `note-invariant-args`), the `dropWhile isSpace` example in Loosemore's note | optimize |
| Liberate case (`-fliberate-case`) | Unroll a recursive function once so that a case on a free variable happens outside the loop | **missing** | optimize |
| SpecConstr (`-fspec-constr`, `-O2`) | Specialise a recursive function for the constructor shapes of its arguments at its recursive calls (no allocation of the `Just`/tuple each iteration) | **missing**.  The candidates are queens (a thunk and a cons per element) and accumulators in tuples | after strictness (it needs to know the argument is evaluated), or in optimize with its own shape analysis; a later step than SPECIALIZE, sharing its copying machinery |
| Exitification (`-fexitification`) | Move a recursive join point's exit code out of the loop | **n/a**: CL `labels` + `return-from` already exit directly | |
| Call arity (`-fcall-arity`) | Eta-expand through `let`-bound functions called with more arguments (foldl via foldr) | **have** (2026-12-29): `backend/call-arity.mumble`, the optimizer `arity`, for `sum`, `length` and `foldl` through `foldr`, nested ones included | optimize |
| **Demand analysis** (`-fstrictness`) | Strictness, *absence* (unused arguments), usage/cardinality (called once), and CPR | **partial**: strictness of function arguments (Consel's fixpoint over and/or terms, `strictness.mumble`) and local variable boxing (`box.mumble`).  **Missing:** absence, usage (single-entry thunks), nested strictness of fields (`Int` inside a tuple), and CPR | strictness: extend the abstract domain |
| **Worker/wrapper** (`-fworker-wrapper`, `-fmax-worker-args`) | Split a function into a wrapper (unboxes) and a worker (takes unboxed, absent arguments dropped, returns unboxed via CPR) | **partial**: `/OPT` entry points with strict `Int`/`Char`/`Double`/`Float` parameters declared fixnum/double-float (`rep-types`), and `ftype` result declarations.  **Missing:** dropping absent arguments, unboxing fields of strict tuple arguments, and unboxed (multiple-value) returns | grin-lower/grin-emit (the `/OPT` entry and its wrapper), using strictness's results |
| CPR, constructed product result (`-fcpr-anal`) | A function always returning a known constructor returns its fields unboxed instead (`(# a, b #)`) | **missing**; EVAL-APPLY-GRIN.md §5.4 item 3 (CL `values`).  `quotRem`/`divMod`, IO's result, and State's `(a, s)` are the candidates | an analysis on LGRIN, and emission with `values` |
| CSE (`-fcse`) | Common subexpressions | **partial**: structured constants are shared (`*structured-constants-table*`).  General CSE is missing; SBCL does some after emission | optimize |
| Late specialise, late demand analysis (`-flate-specialise`, `-flate-dmd-anal`) | Run them again after the rest | n/a until those passes exist | |
| Unboxing strict fields (`-funbox-small-strict-fields`, default) | `data P = P !Int !Int` stores raw ints | **partial**: strict fields are stored evaluated, and a fixnum in a Lisp vector is already unboxed.  `Double` fields are boxed floats in SBCL; a specialised `(simple-array double-float)` layout for all-`Double` records would unbox them | codegen of constructors (`make-tuple`, `make-tagged-data`); representation types (EVAL-APPLY-GRIN.md §9) |

### 2.4 After Core: STG, Cmm, code generation

| GHC | What it does | Yale status | Place |
|---|---|---|---|
| CorePrep: ANF, saturation of constructors and primops | | **have**: GRIN lowering makes `eval`/`delay` explicit.  Constructors and primitives are saturated in FLIC (`app-make-saturated`) | grin-lower |
| Unarise (unboxed tuples and sums to multiple registers) | | **missing**: needs CPR first.  CL `values` is the target | grin-emit |
| Let-no-escape / join points as jumps | | **have**: `block`/`return-from` and `labels`, and self-calls are local `labels` calls (`self-local`); SBCL compiles them as jumps | grin-emit, SBCL |
| Late lambda lifting (`-fstg-lift-lams`) | Lift closures that would be allocated in loops into top-level functions with extra arguments | **missing**.  SBCL allocates closures for `labels` functions that escape, as `MAKE-FUN` does in profiles; lifting non-escaping ones is SBCL's job and it does it | grin (after lowering) |
| STG CSE (`-fstg-cse`) | | **missing**; minor | |
| Tag inference (GHC ≥ 9.4) | Know that a variable holds an evaluated, tagged value across calls, and skip the enter/eval | **partial**: box analysis ("already evaluated" variables), `inline-eval`, and `speculate`'s all-evaluated test.  **Missing:** across function boundaries; the `/OPT` entry assumes nothing about lazy arguments | strictness/box; grin-opt |
| Pointer tagging | The constructor tag and evaluatedness in the pointer's low bits | **n/a, mostly**: SBCL's lowtags distinguish conses, structs and fixnums.  Enumerations are fixnums, lists are conses, Bool is `t`/`nil`.  A thunk is a cons tagged `%thunk-…`, so `forced?` is one compare | runtime (`src/runtime`) |
| Cmm sinking, common blocks, block layout, shortcutting (`-fcmm-sink`, `-fcmm-elim-common-blocks`, `-fasm-shortcutting`, `-fblock-layout-cfg`) | | **n/a**: SBCL's compiler (constraint propagation, its own block layout) | SBCL |
| Register allocation (`-fregs-graph`), LLVM back end (`-fllvm`) | | **n/a**: SBCL | SBCL; `*code-quality*` sets `speed 3, safety 0` |

### 2.5 Runtime

| GHC | What it does | Yale status | Place |
|---|---|---|---|
| Generational copying GC | | **n/a**: SBCL's gencgc (`--dynamic-space-size`) | |
| **Selector-thunk elimination in the GC** | When the GC finds a thunk `fst p` with `p` evaluated, it replaces it by the field, which fixes a classic space leak (Wadler 1987; Sparud 1993) | **missing**, and SBCL's GC cannot do it.  The tuple-pattern fix of 2026-10-10 removed the worst case (nofib simple), but a lazy pattern binding `let (a, b) = e` still keeps all of `e`'s tuple alive while `a` is unevaluated.  Compile-time alternative: when the tuple is known to be evaluated, select eagerly; speculation already does this for cheap selections, and box analysis could do it for every `sel` of a strict variable | grin-opt (`speculate` on `sel`), box |
| Eager/lazy blackholing | Detect `<<loop>>`, avoid space leaks in long thunks | **have**: `force` blackholes (P1); `blackhole-loop` test.  Since 2026-10-12 a thunk being evaluated no longer points at its closure (outside `catch`, where the trail may restore it), so the closure's free variables are not kept alive by the thunk for the evaluation's length, as GHC's blackholing drops them | runtime (`force-thunk`) |
| Heap object layout (GHC: a constructor is a header and its fields; a function closure a header and free variables) | Small objects, less allocation and GC | **partial** (2026-10-12): a one-field constructor is a cons `(tag . field)`, 2 words instead of a 4-word vector (`make-tagged-data`, `tagged-data-select`, `constructor-number` in runtime-utils.mumble); a function value of arity 1 is its Lisp closure, not a FUN struct around one (`make-fun`, `apply-1`), the variadic tuple-dictionary builders being `vfun`s.  LambdaPi allocates 18% less and runs 14% faster; cubicaltt's csystem, univprop, category and opposite now run faster than GHC.  A thunk is still a cons and a closure (GHC: one object); a constructor of 2+ fields a vector with its tag.  Measured 2026-10-15/16 (bench/RESULTS.md): about half of LambdaPi's and Mini-TT's allocation is thunks, nearly all with one or two free variables; a one-object struct thunk would save only 2.5-6% of allocation on SBCL/arm64 (no compact instance header, so a struct of code and two variables is padded to 48 bytes, as cons plus closure is), and struct-per-arity constructors allocate no faster than vectors (20M of six slots: 0.09-0.13 s either way) | runtime |
| Output buffering | `stdout` block-buffered unless it is a terminal | **have** (2026-10-12): it was line-buffered always, a `write` per line (6% of cubicaltt's torsor profile) | runtime (`init-standard-handle-buffering`) |
| Garbage collection | GHC's copying collector with a small nursery; indirections to evaluated thunks are removed by the collector | **n/a, measured**: SBCL's gencgc.  On the LambdaPi and Mini-TT benchmarks (CUBICALTT.md) Yale allocates 1.5–1.6× GHC's bytes (a thunk is a cons and a closure, a constructor a vector with a tag), and GC is 2–7× GHC's time.  LambdaPi's live heap mid-run is about 244 MB (98 MB of conses: thunks, their 16-byte indirections and list cells; 74 MB of thunk closures) against GHC's 68 MB maximum residency, and its GC takes 1.4-1.6 s of 3 s against GHC's 0.28 s.  A 400 MB nursery cuts that GC to 1.1 s at +0.5 GB peak RSS (the default is SBCL's 5% of the 4 GB heap, 214 MB); not made the default.  The nursery (`YALE_HASKELL_NURSERY_MB`) trades memory for GC time; writing evaluated values back into the fields that held their thunks (GHC's indirection removal, done by the mutator) was tried and measured no gain.  `YALE_HASKELL_TIME=1` reports GC time, `YALE_HASKELL_PROFILE=alloc` where allocation happens, `YALE_HASKELL_GC_LOG=1` the heap after each collection | runtime, SBCL |
| Update avoidance (single-entry thunks) | A thunk entered at most once needs no update | **missing**; needs usage analysis (2.3).  It saves the blackhole bookkeeping (three writes per thunk) | strictness/box, runtime |
| Static INTLIKE/CHARLIKE closures | Small `Int`s and `Char`s are shared | **n/a**: fixnums and characters are immediate in SBCL | |

## 3. What to build, in order

Ordered by what the bench programs and nofib profiles show, cheapest
first within the same value.

**Status note (2026-10-16).**  Before building items 3-5, their scope
was counted with tracing over LambdaPi, cubicaltt, happy, the bench
programs and all of nofib (bench/RESULTS.md, 2026-10-16): case-of-case
was declined for size 15 times in all of nofib (bodies of 64 nodes
against the 60 limit), so join points have almost nothing to unlock;
same-module calls of product-returning functions are dictionary
constructors and cold library code (mapAccumL, Data.Map's
deleteFindMin/Max, splitAt), the exception being `fromInteger` on
Rational (numeric literals in Rational code); and the absent-argument
count was mostly dictionaries passed to class defaults, on reference
counts that look stale for imported functions.  These counts are
static, not profiles, so they would not show a hot spot outside this
corpus, but no profile here points at these passes.  They are left as
future work, to take up when a program shows them (a tuple-accumulator
loop, a Rational-heavy program).  What the profiles do show is GC on
LambdaPi-style programs (about half their time: live thunks and
evaluated-thunk indirections; section 2.5), which is the better next
target: update avoidance, eager selection, and the nursery default.  Each item should get a switch
(`*grin-optimizations*` style, or a name in `*optimizers*`) and a
bench/RESULTS.md entry.

1. **Specialise** (done 2026-10-11): doc/plans/SPECIALIZE.md; a step in
   `optimize-top`'s iteration loop, before strictness.  Expected
   foldable 7.5× → ~2×, mapcount 3.5× → ~1.5–2×; measured mapcount
   3.6× → 2.2×, statemonad 6.3× → 4.1×, foldable 7.6× → ~6×
   (foldable's remaining time is the derived `foldr`'s thunks, not
   dictionaries).  Specialization exposed a code-generation bug, fixed
   with it: a recursive let's strict bindings were computed before
   later bindings' thunks existed (`order-letrec-bindings`).
2. **Library inlining audit**: mark the small wrappers `Inline`, as this
   round did for `forM_`, `Data.IORef`, State, MArray, `liftA2`, and
   (2026-10-11) `fmap`/`>>=`/`return` for Maybe and a direct `compare`
   for Int, Integer, Char, Float and Double (it was the class default
   through `==` and `<=`).  The
   cheap substitute for a size heuristic.  A size-based
   `can-inline?` for non-recursive functions under N FLIC nodes,
   counting argument shapes as GHC's discounts do, would make most of
   the annotations unnecessary.
3. **Demand analysis upgrades** in strictness.mumble:
   - dictionary parameters strict (`-fdicts-strict`): already so
     (`var-force-strict?`, found 2026-10-11);
   - absence: drop unused arguments in `/OPT`;
   - strictness of tuple fields (a strict `(Int, Int)` argument whose
     fields are used strictly).  This feeds item 4.
4. **Worker/wrapper with CPR and unboxed returns** (CL `values`):
   EVAL-APPLY-GRIN.md §5.4 items 3–4.  Expected: State's `(a, s)` pairs
   (statemonad allocates 418 MB), `quotRem`, and `divMod` loops.
   (2026-10-15: State's pairs inside an inlined `step` went with case
   of known constructor instead, statemonad 4.5x -> 1.2x; what is left
   for CPR is pairs returned across a call that is not inlined.)
5. **Case of case** in FLIC (partial, 2026-10-11: `let-case-of-case`
   for an `if` over known constructors and a small body): cheap, and it
   compounds with inlining (`maybe`, `either`, `uncurry`, and `when`
   over a comparison).  Join points would let it handle larger bodies.
6. **SpecConstr** after Specialise, sharing its copy-and-memo
   machinery: queens and list-comprehension generators.
7. **Float in** (started 2026-10-16: into `if` branches, above), **full laziness** (done 2026-12-29: `float`),
   and **CSE**.
8. **Usage analysis and update avoidance**; **eager selection** of
   fields of evaluated tuples (the selector-thunk leak).  **One-shot
   state lambdas** (GHC's state hack): done 2026-10-15.  A lambda is a
   state lambda when one of its parameters is passed directly where a
   function's type has `SystemState` (a primitive's, `returnIO`'s, or
   any typed global's argument of type `IO a`, seen through newtypes
   such as `ST s a` over `IO a`); let-hoist-lambda then moves any
   binding into it (`state-lambda?` in optimize.mumble,
   `*state-hack?*` to turn it off).  Deciding by use rather than by a
   mark avoids both earlier failures (2026-10-14/15: a mark set where
   FLIC is built was lost by the rewrites that make ioref's hot
   lambda, an eta-expanded function's fresh state argument).  ioref
   0.256 s / 560 MB -> 0.045 s / 0 MB, integrate 0.077 s / 186 MB ->
   0.019 s / 58 MB (bench/RESULTS.md).  As in GHC, an action that is
   shared and run many times repeats the work moved into it.
9. **General RULES** as an annotation, with the foldr/build identities
   moved into the Prelude as rules.

Not worth doing on this platform: Cmm-level passes, register
allocation, pointer tagging, exitification, and STG CSE.  SBCL and the
Lisp representation cover them.

## 4. How to tell a pass is worth keeping

- `bench/compare-ghc -n 3` before and after: the ratio column, and the
  allocation column ("Yale MB"), which does not depend on machine load.
- `YALE_HASKELL_PROFILE=1 bin/yale-haskell …` for where the time goes;
  `bin/yale-haskell compile F --emit optimize,grin,lisp` for what the
  pass did.
- `make test`, `tools/conformance/extensions.py` and
  `tools/conformance/nofib.py` for correctness (nofib 68 at this
  writing); and compile time (`YALE_HASKELL_TIME=1` prints it).
