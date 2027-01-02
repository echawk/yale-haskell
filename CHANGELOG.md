# Changelog

Version numbers are MAJOR.MINOR.FEATURE.FIX:

- **major**: 4.0.0 is reserved for the release in which no mumble code is
  left (doc/plans/MUMBLE-TO-CL.md); until then it stays 3;
- **minor**: a milestone: a substantial new capability, or a change that
  breaks programs or interfaces that compiled before (marked
  **breaking** here);
- **feature**: a release of accumulated small features, libraries and
  extensions (one release for a batch of work, not one per change);
- **fix**: a release of bug and conformance fixes only.

3.0.1.0 to 3.0.15.0 were first numbered 3.1.0 to 3.15.0 (and 3.0.1.1 was
3.1.1); commit messages of that time use the old numbers.

The version is `*haskell-compiler-version*` in
`src/compiler/top/globals.mumble` and `:version` in `yale-haskell.asd`;
both change together, with an entry here.  The version is part of every
compiled interface, so a new version recompiles cached units.

## Unreleased (since 3.1.0.0)

Toward Agda 2.8.0.2 and the rest of its dependency chain
(generic-deriving, ListLike, process-extras, regex-tdfa, uri-encode,
vector-hashtables, zlib, pqueue, nonempty-containers, invariant,
profunctors, monad-control, pretty 1.1.3.6: about 80 packages build).

- **Types:** instances on lists and records indexed by types, typed
  interpreters, equality superclasses (`class (Elem c ~ Int) => C c`) and
  instances told apart by kind (servant's `Server`) compile; a strict
  binding with an overloaded signature no longer crashes the program;
  ImplicitParams, ApplicativeDo and QuantifiedConstraints work without the
  modern Prelude (YHS-1.14).
- **Right programs that were refused** (YHS-1.15): of GHC's own programs that
  are only compiled, 2,541 of 2,737 are accepted (2,349 before).  Polymorphic
  fields in GADT syntax, constraints and equalities in constructors' contexts,
  several standalone derivings of one type, `import Prelude hiding (Monad(..))`
  with the module's own `>>=`, superclasses that decide a type, pattern synonyms
  with fields, arrow commands with arguments, implicit parameters in functions
  without a signature, type arguments of constructors.
- **Threads:** two threads that throw exceptions at each other no longer hang
  now and then, and a second exception on the way to a handler no longer passes
  it over (YHS-1.16).
- **Signatures with gaps** (`f :: _ -> Int`): what the signature says is
  checked, and without PartialTypeSignatures the error names the type that
  belongs in each gap and prints the whole signature (YHS-1.18).
- **Constraints for each type of a list** (sop-core's `All c xs`), functions
  that take a class as an argument (`f @Show`), and arithmetic on type-level
  numbers that works backwards (`x + 3 ~ 5`).  A recursive function under
  `All Show xs` could show a value as another type's; it does not now
  (YHS-1.19).
- **Programs in library styles:** a pattern synonym's fixity counts in
  expressions (with `infixr 5 :-`, `1 :- 2 :- 3` was read as `(1 :- 2) :- 3`);
  `Ix`, `Array`, `Complex` and `Ratio` must be imported, as in GHC, so a
  program's own types may have those names; `SomeException e` builds the
  exception it matches; a pattern may stand on a field that carries its own
  constraint; Template Haskell's `isInstance` and `reifyInstances` answer as
  GHC's (YHS-1.20).
- **Wrong code, mended:** data types whose constructors hold only dictionaries
  matched the wrong branch (YHS-1.23); a method used at a type argument, and an
  instance whose context gives a class only by way of two superclasses, could
  take the wrong dictionary (YHS-1.24); arrays indexed by a derived type did
  not check their bounds (YHS-1.25); a function that ends in an error could be
  taken for an endless loop (YHS-1.26).
- **Wrong programs refused:** signatures with a constraint on a type that
  nothing decides (YHS-1.21), and `coerce`, newtype deriving and `deriving via`
  where the roles forbid them; `type role` is enforced (YHS-1.28).
- **Types:** classes passed as arguments and matched on (YHS-1.22), `*` as a
  type (YHS-1.27), `withDict` at type variables and constraints on types
  without variables, `Given Int =>` (YHS-1.30).  A dictionary that is a plain
  value is computed only when it is needed (YHS-1.29).
- **More programs in library styles** (YHS-1.32): a type family whose equation
  uses the family itself no longer sends the type checker round for ever;
  constraints may have sums beside `<=` (`i + 1 <= n`); `cmpNat`, `cmpSymbol`
  and `cmpChar`.
- **Real programs** (YHS-1.37 to YHS-1.40), each compared with GHC on its own
  tests: fgl, atp-haskell, regex-tdfa, Earley, 214 Advent of Code programs,
  the Scheme interpreter husk, c2hs, and the compilers of Koka, 59,000 lines,
  and of Elm, 35,000 (YHS-1.43)
  (doc/plans/REAL-WORLD-TARGETS.md).  Wrong code that they and programs in
  library styles showed is mended: a branch of a GADT match with another type
  than the match allows passed (YHS-1.33), a failed pattern in `do` ignored
  the monad's own `fail` (YHS-1.34), instances whose constraints another
  instance takes apart, or whose superclass is at a larger type (YHS-1.37,
  YHS-1.38).
- **Modules compile in several processes:** one per processor, at most four;
  `-j N` or `$YALE_HASKELL_JOBS` says how many (YHS-1.42).  On four
  processors Koka compiles in 26 s, where one process
  takes 70, and the first use of State, Map and Text takes 6 s, from 12.
- **Programs start faster:** `make` puts the common library modules into a
  second executable, and programs run in it by themselves: one that uses
  State, Map and Text starts in 0.1 s, from 0.5, and with half the memory
  (YHS-1.44).  `make WARM=no` and `YALE_HASKELL_LIBRARY_IMAGE=no` leave it out.
- **binary** is a port of the whole package, 0.8.9.1, and it, ByteString
  builders and memory for small pieces (`mallocForeignPtrBytes`,
  `newByteArray#`) no longer go byte by byte or piece by piece through the
  host: the Elm compiler makes a small program in 0.5 s, from 6.7 (YHS-1.43).
- **Mended:** `hGetBuf` and `hPutBuf` on a handle with a text encoding move
  bytes; `unsafeInterleaveIO` does not evaluate its action at once (YHS-1.43);
  a second load in the interactive system sees each instance once (YHS-1.44);
  with several processes, a match on `cmpNat`'s result could be a type error
  (YHS-1.45).
- **Updates of records with many fields** are copies with a change: a module
  with a hundred updates of a record of 90 fields compiles in 3 s, from 25
  (YHS-1.41).
- **Text and ByteString** taken apart from the front (`uncons`, `tail`,
  `splitAt`) share the original, where each step copied the rest (YHS-1.40).
- **`UArray`** holds evaluated elements, as GHC's: an array updated again and
  again no longer keeps every version (YHS-1.39).
- **Exceptions:** `show` of a caught `error` has its call stack, and a failed
  `assert` is an `AssertionFailed` (YHS-1.40).
- **Template Haskell:** `reify` gives the kinds of type variables (YHS-1.36).
- **Library:** run-time errors, small integers, `read` and `printf` agree with
  GHC in about 1,500 calls compared; reading a Double is about five times
  faster (YHS-1.25).
- **Temporary files:** a directory left by a killed process of another user no
  longer stops a program with "Permission denied" (YHS-1.31).
- **Template Haskell:** `[d| |]` numbers its names and keeps the order written;
  `do`, tuple sections and record dots stay as written (YHS-1.27).
- **Library writers' own type errors** (`TypeError`, GHC.TypeLits) are shown
  as written (YHS-1.17).
- **Safe mode:** `YALE_HASKELL_SAFETY=1` or `3` compiles programs and
  library modules with type checks, and `make SAFE=1` builds a compiler
  whose Prelude and runtime have them too (README.md).
- **Faster programs:** over nofib's 99 programs the time is about two
  to three times GHC -O2's (bench/RESULTS.md).  New in the optimizer: full laziness,
  a module's own functions inlined where they are used once, values bound
  in the branch that uses them, arities of
  functions defined together, the list monad's steps merged into loops, and
  small functions (a hand-written state monad's bind) inlined.
  `Int64`, `Word64` and their kin, `gcd`, and `truncate`, `round`,
  `isNaN` and the other methods of `Double` and `Float` use the host's own
  arithmetic, and `show` of numbers and tuples is ordinary code.  Library modules compile in less than half the time.
- **Error messages:** a compile error shows its line of the source, the
  part that is wrong underlined, and what is wrong with it; where a name is
  misspelled or an import or `deriving` is missing it says so.  Messages
  begin `FILE:LINE:COLUMN: error: [ID]`.  At the prompt they show what was
  typed.
- **Run-time errors** say where they came from.  `HasCallStack`
  (GHC.Stack) gives real call stacks; `error`, `undefined`, `head`,
  `tail`, `last`, `init`, `!!`, `read` and `fromJust` report where the program
  used them, and a failed match its place (`f.hs:5:1: Non-exhaustive patterns
  in function f`), as GHC does.  An uncaught error begins with the
  program's name, and shows the line of the source when the file can be
  read.  **Changed text:** `head{PreludeList}: head []` is now
  `Prelude.head: empty list`, and the like.
- **Changed: wrong instances and type families are refused** as GHC does: a
  method's signature that is less general than its class's, two instances that
  disagree on what a functional dependency decides, and `F a` used as a type
  that nothing says it is (YHS-1.17).
- **Changed: programs refused** that GHC refuses too and that were let
  through, though they could take a value of one type for another: an argument
  that is not as polymorphic as a `forall` in its place asks
  (`runST (newSTRef 0)`), a constructor's hidden type used as a known one or
  outside of its match, and a local signature with a type variable for the
  one type of a variable from outside.  `runSTArray` and `runSTUArray` have
  their `forall s.`.  `YALE_HASKELL_RIGID=0` turns the checks off.
- **Kinds:** a type used with the wrong number of arguments is an error that
  names it, in declarations and signatures: `Maybe Maybe`, `Monad Int =>`,
  `Functor a => a`, `P Int` for `data P f = P (f Int)`.  Such types were let
  through, or came out as another error at some use.  `YALE_HASKELL_KINDS=0`
  turns the check off.
- **`coerce`** and `deriving .. via` between types that are not the same but for
  newtypes are errors (`coerce (3 :: Int) :: Bool` compiled, and printed
  `True`).
- **Type families:** two instances of an open family that say different things of
  one type are an error, and so is a newtype whose constructor has a context or
  hides a type.
- **PolyKinds:** a class may have instances at `Maybe`, at `Maybe Char` and at
  `f a`.
- **Comparisons:** `compare` of lists, tuples and derived types looks at each
  part once.  It looked two or three times, and that at every level of
  nesting when a type's `==` is made of its `compare`.
- **Text encodings:** `hSetEncoding`, `hSetNewlineMode`, `mkTextEncoding` and
  `setLocaleEncoding` work (UTF-8, Latin-1, UTF-16, UTF-32 and others).
  **Changed:** a byte that is not text in a handle's encoding is an error
  when it is read, as in GHC, not U+FFFD; ByteStrings read from standard
  input and written to standard output are the bytes, whatever they are.
- **Characters:** `isPrint`, `isSpace`, `isAlphaNum`, `isUpper` and
  `isLower` follow Unicode's general categories, as GHC's do.
- **Compile errors checked:** `tests/messages` holds 145 small wrong
  programs with the whole message for each; two crashes, an endless loop and
  about 35 unclear messages it showed are mended.  Exporting a name that is
  not defined is now an error.
- **`-fdefer-type-errors`** and `-fdefer-typed-holes`: a type error is a
  warning, and an error when the program comes to it.
- **GHC's testsuite:** 918 of the 1,054 programs that
  tools/conformance/ghc_testsuite.py runs pass, from 599.  What fails is
  listed by cause in doc/plans/CONFORMANCE.md.
- **Wrong results fixed:**
  - `>=` and `>` were each other for tuples of eight parts or more.
  - A record pattern's fields are matched in the order they are written
    (`f T {y = True, x = True}` looks at `y` first), not the constructor's.
  - `Strict` makes the patterns of `do`, comprehensions, `case` and guards
    strict, not only those of functions, lambdas and `let`; and `~p` under it
    is `p` as it is without it, so `~(a, b)` is matched at once.
  - A type with one constructor and one lazy field (`data B a = B a`) was
    represented by its field, so that `B undefined` was itself undefined:
    `evaluate`, `seq`, `$!`, `!` patterns and strict fields evaluated the
    field.  It now has a cell of its own; strict and unlifted (`Int#`)
    fields, and newtypes, need none.
  - A constructor matched where it is built evaluates its strict fields
    (`case U undefined 1 of U _ y -> y`, U's first field strict).
  - A method whose own context constrains a multi-parameter class's
    variable (`m :: (Show r, Monad m) => ..` in `class L r e`) got its
    dictionaries in the wrong order when called through a dictionary.
  - `(fst p, snd p)` is a pair also when p is undefined or defined by it.
  - An array of characters (`writeCharArray#`) held the wrong bytes.
  - `instance (Num a, Num b, a ~ b) => ..` mixed up its dictionaries.
  - Default methods of an instance for every type whose context has a
    multi-parameter constraint (`(Container a b, Num b) => Num a`), which
    stopped the compiler before.
- **Accepted now:** `deriving instance (Eq (T Int))`; a literal pattern
  under a constructor whose context brings its class; `instance C a` used
  at a signature's type variable.
- **Instances that refer to themselves** (`Show (f (Fix f)) => Show (Fix
  f)`) compile.
- **New options and extensions:** `--main-is` (GHC's `-main-is`);
  NamedDefaults, exported and imported.
- **Numbers:** `realToFrac` between Float and Double is the conversion itself,
  so that infinities stay infinities; a shift by a negative count, and
  minBound divided by -1, are the exception Overflow.
- **Exceptions:** `throwTo` and `killThread` return once the exception is
  raised, none is lost, and a handler runs masked, as in GHC.
  PatternMatchFail, RecSelError, RecConError, NoMethodError and
  NonTermination catch the runtime's own errors, which ErrorCall no longer
  does.  An exception inside a string being written is caught as itself.
- **Type system:**
  - ImplicitParams: `?x :: t` is PreludeModern's `IP "x" t`, `?x` is
    `ip @"x"`, and `let ?x = e` gives the constraint to its body.
  - Equalities on type family applications (`SubstArg a ~ a`,
    `F a ~ Int`) in signatures and constraint synonyms are kept as
    TypeEquality constraints: unified where wanted, reducing the
    application where given.  `~` needs only TypeFamilies or GADTs.
  - Equality superclasses (`class (item ~ Item full) => ListLike full
    item`) and superclass functional dependencies; fundep improvement
    through an instance unifies only the determined positions.
  - Constraint families (`type family All c xs :: Constraint`) are
    classes whose dictionaries are the tuples of what they reduce to.
  - GADT matches refine pattern variables' types, with the clause
    linked to its signature first; signatures are checked before
    bodies; rank-N callbacks with contexts.
  - Coercible: `coerce` unifies up to newtypes.
  - MonoLocalBinds (with TypeFamilies or GADTs); ConstrainedClassMethods;
    a constraint at a concrete type without an instance is kept as a
    given; instances at a variable application, `C (t a)`.
  - Constraints over lists of types: a family of constraints named by a
    standalone kind signature, a constraint a GADT match refines
    (`showAll :: All Show ts => HList ts -> ..`), and families that repeat
    a variable (`F a a = ..`).
  - ImpredicativeTypes: polymorphic values in lists, Maybe and tuples, and
    patterns that take them out.
  - Arithmetic, comparison and symbol operations on type literals
    (`n + 1`, `n * m`, `CmpNat`, `AppendSymbol`), `someNatVal`,
    `sameNat`; NoStarIsType.
  - Classes without parameters.
  - A match on `Refl` (or `HRefl`) makes a signature's type variable the
    known type: `f :: a :~: Int -> a; f Refl = 0`, in clauses, `case`,
    guards and `do`.
  - Constraints as types: `Dict (Show a)`, `withDict @(C a) x k`; a
    constructor may carry any constraint (`C a b =>`, `c a =>`,
    `(?x :: t) =>`); implicit parameters in a named constraint.
  - An associated type's default (`type Elem f = Int` in the class) is used
    by the instances that give none; it was ignored before.
  - `Type.Reflection`: the patterns `App`, `Fun`, `Con` and `TypeRep`,
    `withTypeable`, `splitApps`, `decTypeRep`.
  - Type arguments for a parameter with a polymorphic type (`k @Int`); a
    constraint without variables that only the caller can solve
    (`bar :: C Int => ..`); a superclass met by an instance for every type.
- **Records:** `r {name = x}` where several types have a `name`, in the
  module and imported; `e.f` uses an instance of HasField written by hand,
  so a field can be computed; `(f x).y` and `r{..}.y`.
- **Template Haskell:** declaration quotes of classes, type families, GADTs,
  contexts, fixities and deriving clauses; expression quotes of record
  construction, update and type applications; splices that name local
  variables; `reify` of method contexts and of infix, existential and GADT
  constructors.  **Changed text:** `show ''Bool` is `GHC.Internal.Types.Bool`,
  the module that defines it in GHC 9.14, and likewise for base's other
  names.
- **Typeable:** a dictionary taken from a superclass knows its type's
  arguments (`typeOf [1::Int]` through `Data` gave `[]`, not `[Int]`).
- **Real programs:** alex, BNFC, djinn, happy, hsc2hs, language-c, lhs2TeX,
  MicroHs, pointfree with haskell-src-exts, and Cabal's reader of `.cabal`
  files give the output of their GHC builds
  (doc/plans/REAL-WORLD-TARGETS.md).  For them:
  - **base's instances:** about 610 instances that base, containers, mtl,
    transformers, deepseq and template-haskell have and the library lacked
    (`Bits (Identity a)`, `Read1`, `MonadZip`, `Data (Map k a)`, ..).
  - **Lazy ByteString and lazy Text** are lists of strict chunks, so an
    endless one can be used and `fromChunks` keeps its chunks.
  - `toUpper`, `toLower` and `toCaseFold` of a Text by Unicode's full
    mappings; `Text.Printf` with all of base's formats and its classes.
  - About 50 more modules, among them Control.Monad.Catch,
    Control.Concurrent.STM.TArray and TSem, Data.Array.Storable,
    Data.Text.Lazy.Read, Data.Type.Ord and several of `GHC.*`.
  - **Changed results:** `showFFloat (Just 1) 0.25` is `0.2`: a tie goes to
    the even digit, as GHC's base has it (the Report rounds up).
  - **Names removed:** `System.IO.Error.catch` (base has only
    `catchIOError`), and about 200 names that GHC's Data.Binary,
    Data.Dynamic, GHC.List, GHC.Conc, Data.Array.ST and others do not
    export.
  - Errors of files say what GHC's do: `f: openFile: does not exist (No
    such file or directory)`.
  - **Threads:** a thread that waits to read one handle no longer stops the
    others from using theirs; programs that run several processes could hang.
    `timeout` ends a `readProcess` that takes too long.
  - **Compiler:** two local functions that call each other, with
    constraints on the enclosing signature's variables; the order of an
    instance's dictionaries when its context has a multi-parameter
    constraint; one file found under two names; CR LF line ends with CPP;
    file names with a dot; an instance for every type in a cached unit; a
    number in an overloaded list is defaulted (`Set.fromList [1, 2]` with
    OverloadedLists).  An import list's wrong names are reported all at
    once.
  - **Faster start:** a program that imports Control.Monad.State loads in
    0.4 s, from 1.0.
- **Prelude and rebinding:** NoImplicitPrelude; RebindableSyntax for literals
  in patterns, n+k, negation, labels, lists and strings as well; `rec` and
  `mdo` in a QualifiedDo block; NoMonomorphismRestriction.  A program may
  use the names of the compiler's own Prelude that base's does not export
  (`Complex`, `:+`, `rangeSize`, a type `Ix`).
- **More records and classes:** fields that several types have in import and
  export lists; selectors of GADT fields; nested updates `e {f.g = v}`;
  labels `#Foo`, `#3`, `#"a b"`; GADT syntax in `data instance`; classes
  named by an operator (`class a :=> b`); a class variable that only an
  instance's context or head mentions.
- **Template Haskell, more quotes:** data families, foreign imports, implicit
  parameters, promoted constructors and literals; splices written without
  `$( )`; unresolved operators; `reifyFixity`; `recover`.
- **Syntax:** `proc` commands: `case`, `\x ->`, `rec`, `(| e c |)`; list
  patterns and ranges with OverloadedLists; RebindableSyntax's `do` and
  numeric literals; ExtendedDefaultRules; `1__000`.
- **More syntax:** `\cases`; or-patterns; n+k patterns with NPlusKPatterns;
  infix type variables; `rec` with Arrows; ApplicativeDo; RebindableSyntax's `if`; UnicodeSyntax;
  MultiWayIf layout; record pattern synonyms (`pattern P{f} = ..`) and
  `P {}`; `x :: t | g = e`; `forall {k}`; naked top-level splices
  starting with a bracket.
- **Modules:** mutually recursive modules (an import cycle is compiled
  as one unit); `hiding (T(C))` and `hiding (T())` follow GHC; a
  class or type exported with `(..)` keeps a member whose name clashes
  with another import.
- **ECL:** two compilers started at once on an empty unit cache no longer
  trip over each other's locks.
- **Deriving any class:** `deriving anyclass C` for a type with parameters
  gets the context that C's default signatures need (`data T a = ..
  deriving anyclass ToJSON` is `ToJSON a => ToJSON (T a)`), as GHC infers
  it; it was empty, and the program rejected.
- **Deriving:** Generic and Generic1 with GHC's `Rep`, `from` and `to`
  (balanced sums and products, metadata, URec for unlifted fields), and
  base's types' instances; newtype deriving of multi-parameter classes,
  through shared dictionaries and with inferred contexts; standalone
  deriving keeps its context; Functor, Foldable and Traversable through
  tuple fields.
- **Low-level:** some 400 more of GHC's primitive operations (sized
  integers, unaligned access, compare-and-swap, exceptions, STM and
  threads by State#), GHC.Num.Integer, GHC.Num.Natural, GHC.Classes,
  GHC.Enum, GHC.Magic, GHC.OldList, Data.STRef.Lazy, threadStatus,
  listThreads, showHFloat, showBin, bitReverse8 to 64.
- **Libraries:** GHC.Float, GHC.Ix, GHC.Fingerprint.Type,
  GHC.IO.Exception, GHC.Compact, Data.Array.Unsafe, Data.String.UTF8,
  STM's TVar, TMVar, TChan, TQueue and TBQueue modules, mtl's
  Writer.Lazy and Writer.Strict, MonadFix for the transformers, more of
  NonEmpty, IsList for Text, ByteString and Seq.
- **Tools:** `tools/microcabal/yale-hsc2hs`, hsc2hs's constructs for the
  Yale backend; newtypes cross the FFI as their fields.  MicroCabal's
  Yale backend as proposed upstream (echawk/MicroCabal, branch
  yale-backend); `mcabal` passes `--yale`.
- **ECL:** exceptions, threads, MVars, STM and GHC.Exts's primitive
  operations work there (their runtime was loaded on SBCL only), and so do
  files, directories, processes, pipes and signals (over CFFI, where they
  were SBCL's sb-posix).  Int arithmetic wraps.  A first compile takes much
  less time and memory.  doc/plans/PORTABILITY.md has the count of tests and
  what still depends on SBCL.
- **Haskell in Lisp:** `#@hs{ ... }#` blocks in Lisp files, with Lisp
  splices and values converted by type, and the ASDF system
  `yale-haskell/runtime` (doc/EMBEDDING.md, `make embed-test`).
- **Driver (breaking):** Haskell 98 is the default language; `make`
  builds only the Haskell 98 executable, and Haskell 1.2 needs `make
  haskell-1.2` and `--haskell1.2`.
- **Fixes:** `indexArray#` gave an unevaluated element (aeson's Array
  values encoded wrongly or faulted); `-X` extensions applied to the
  library's own modules (`-X OverloadedStrings` made Data.String
  import itself) and broke REPL input; a crashed compile's unit locks
  made later runs recompile for ten minutes; installed packages were
  not cached at the REPL.
- **Performance:** mutable array primitives and IO primitives'
  wrappers are inline (starray -24%); `bench/compare-ghc` reports GHC's
  allocation.
- **Documentation:** doc/GUIDE.md (Yale Haskell in place of GHC and
  cabal), README's "What to expect".

## 3.1.0.0 (2026-10-21)

- Toward Agda's dependency chain (aeson, async, blaze-*, generic-data,
  STMonadTrans, equivalence, filelock, filemanip, unix-compat ...):
  type-level literals ("text", 3, 'c') with KnownSymbol, KnownNat,
  KnownChar and type-level (+); classes as type arguments; GADT type
  refinement for pattern variables and pattern guards; multi-parameter
  classes in deriving clauses, newtype deriving through transformers'
  contexts; DefaultSignatures with t n ~ m; InstanceSigs' foralls;
  catch-all instances with superclasses and multi-parameter contexts;
  constraint synonyms (eta-reduced, with equalities and constraint
  families) in instance and class contexts; type-operator fixities across
  modules; Data.Type.Bool; unix's System.Posix (Files, Process, Temp,
  Time, Unistd); System.Directory's canonicalizePath and the XDG
  directories; bytestring's Builder.Extra and Builder.Prim.Internal;
  MicroCabal reads CPP-only .hsc sources.
- GHC primops for packages written against GHC.Exts (primitive, vector):
  arrays, byte arrays (malloc'd memory), Addr#, MutVar#, MVar#, stable
  pointers, threaded by the State# token (GHC.PrimOps,
  src/base/primops-runtime.lisp), and GHC's internal constructors as
  pattern synonyms (GHC.IO's IO, GHC.ST's ST, STRef, IORef, Ptr, W8#, I8#
  ...), bundled with their types in export lists.  AllowAmbiguousTypes
  for ordinary functions; a class's variables scope over its default
  methods (ScopedTypeVariables); a class's associated families are in
  C(..); local newtype deriving of a local class; lowercase GHC pragmas;
  T(..) of an abstract imported type exports T.  Libraries: Read1/Read2's
  ReadPrec methods, Writer.CPS and RWS.CPS, Data.Array.Byte,
  HsBaseConfig.h, Fixed's Enum and Read, Hashable Ratio and Fixed,
  Data.Hashable.Lifted, GHC.Exts' Down, sortWith, groupWith, the.
  MicroCabal: per-package CPP options (patches/NAME.cpp-options),
  -ffake-ghc by default, patches for data-fix and primitive.

- The time package, ported (version 1.15: calendars, local time, time
  zones, formatting and parsing, ISO 8601), replacing the minimal
  Data.Time.  Typed Template Haskell (`[|| ||]`, `$$( )`) on the untyped.
  Pattern synonyms: a signature types the arguments (also in other
  modules, through typing functions in the template), and a synonym with
  views can be used in a lambda.  Signatures on tuple pattern
  components; a lambda's `->` inside a view pattern's expression;
  `{-#UNPACK#-}` under MagicHash; a package's default extensions in the
  dependency scan (MagicHash's implicit GHC.Exts); happy's generated
  parsers' GHC-only `#error`.  MicroCabal: happy and alex build and
  generate `.y`/`.x` modules; internal libraries; renamed
  reexported-modules; data files kept on install.

- Libraries for packages on the way to Agda and jni: the binary package
  (Data.Binary, .Get, .Put, .Builder, with binary's encodings),
  Data.Text.Encoding (and .Error, Data.Text.Lazy.Encoding),
  Type.Reflection, Data.Type.Coercion, GHC.TypeNats, GHC.TypeLits'
  classes and singletons (no type-level literals), GHC.OverloadedLabels,
  Control.Exception's SomeAsyncException and blocked-thread exceptions,
  TBQueue, and Hashable ThreadId.  `~~` and qualified equality
  operators in contexts.  MicroCabal patches for async and boring.

- Parallelism: Control.Parallel (`par`, `pseq`) and
  Control.Parallel.Strategies (the parallel package's interface).  With
  `+RTS -N[n]` (or `GHCRTS`) sparks run on a pool of lparallel worker
  threads, and thunk evaluation is thread-safe from the first spark;
  `getNumCapabilities` and `numCapabilities` report n.  `+RTS ... -RTS`
  options are no longer passed to the program.  Tests in
  tests/haskell98/parallel/ (the test runner reads a test's program
  arguments from its `.args` file).

- Refinement types (milestone 2 of doc/plans/LIQUID-HASKELL.md):
  `--liquid` checks top-level functions against `{-@ @-}` refined
  signatures, type aliases and `assume`s with Z3 (first-order Int and
  Bool code); yale-liquid is in the image, without its Prolog
  cross-check, and `make liquid-test` runs its tests.

- Deriving: classes of type constructors through a newtype (Bifunctor
  (Biap bi)), with the field's flexible context (Ord1 (bi a)); derived
  Functor, Foldable and Traversable with a context on an application
  (Functor (bi a)); derived Read for such fields.
- A class method with its own multi-parameter constraint keeps the class's
  type variable as the carrier (profunctors' (#.)).
- A synonym for a polytype as an argument's type ((p :-> q) -> ...), and
  as a constructor field's type, also when defined in the same module.
- RankNTypes: a polytype inside another that uses its type variables
  (forall r. (forall x y. p x y -> r x y) -> r a b) keeps them apart; a
  lambda given for a polytype argument has polymorphic variables where
  the polytype has polytype arguments; f $ x with the Prelude's $ is
  typed as f x, so x may be given for a polytype (Copastro $ \n -> ..).
- Derived Functor over function types (r -> a, (a -> b) -> t) and
  polytypes (Bazaar's forall f. Applicative f => (a -> f b) -> f t).
- A local binding's constraint on an application (Read (p b a)) is passed
  to the enclosing binding; Eq is taken from a given Ord at an
  application.
- In a module with base's Prelude, a Num instance whose type's Eq or Show
  needs more than it gives gets an error in that superclass slot (base's
  Num has none).
- transformers' Contravariant instances, and base's for the generic
  representation types and Alt.  bifunctors and contravariant build.
- Template Haskell: quoted names ('f, 'C, '(:), ''T, ''(~)) under
  TemplateHaskell or TemplateHaskellQuotes; in a type the tick is still
  DataKinds' promotion.  th-abstraction builds.
- Template Haskell: expression splices, $(e) and $x, of imported
  functions (milestone 2 of doc/plans/TEMPLATE-HASKELL.md); a name the
  module defines gets a stage-restriction error; --printers splices
  shows each splice's code.
- Template Haskell: quotes, [| e |] (or [e| |]), [p| p |] and [t| t |]
  (milestone 3): binders get newName's names, outer locals are lifted,
  global names are NameG's (the module's own too, inside a splice), and a
  splice inside a quote is part of its code.  The TH paper's power,
  printf and scoping example work.
- Template Haskell: declaration splices ($(e), $x, or an expression alone
  at the top level), [d| |] quotes, and reify of types, constructors and
  imported variables, the module's own types included (milestone 4).
- Multi-parameter superclasses (class (MonadReader r m, ...) =>
  MonadRWS r w s m) hold wherever the class does; a class without
  methods may have instances with contexts.  mtl's MonadRWS.
- Fixes for constraints on applications of type variables: two given
  constraints of one class (Show (f a), Show (g a)) each give their own
  dictionary (one was used for both); a subclass given (GOrd (f p))
  gives its superclasses; deriving infers such a context (Eq (f a)) as
  GHC does.
- A GADT match whose right-hand side needs no type refinement gets its
  type from the signature, so its constraints are not ambiguous.
- A pattern signature binds its type variables not in scope over the
  clause; GeneralizedNewtypeDeriving derives Enum through the field.
- Instances of a multi-parameter class overlap only when their types can
  be the same (synonyms expanded): GRead1 v (D1 d f) and GRead1 v (C1 c f).
- GADT constructors may have an operator's application as their result
  (Refl :: a :~: a); a context without forall in an argument
  ((a ~ b) => r); a fixity declaration for a type operator.
- A data family's constructors may be exported with it (F(C, ...)).
- Libraries: Data.Type.Equality; Control.Monad.Signatures and the
  transformers' liftCatch, liftCallCC, liftListen, liftPass; mtl's
  Control.Monad.RWS.Class; GHC.Generics' URec types and metadata classes
  (Datatype, Constructor, Selector, Fixity, ...); GHC.Exts' comparison
  primops and coerce; Bifunctor, Bifoldable, Bitraversable for tuples up
  to 7.  MIN_VERSION_template_haskell is 2.24, containers' 0.8.1.
- mcabal: a package's module that Yale Haskell's library has is not
  staged (a compatibility package's backport would hide the library's);
  a patch for transformers-compat.  transformers-compat and exceptions
  build.
- Template Haskell, milestone 1 (doc/plans/TEMPLATE-HASKELL.md): the
  library.  Language.Haskell.TH and its Syntax, Lib, Lib.Internal, Ppr,
  PprLib, Quote and LanguageExtensions modules are template-haskell
  2.24's, from GHC's sources (ghc-internal 9.1401.0, ghc-boot-th 9.14.1),
  with Q over IO.  Syntax is built with the Lib functions, run with runQ,
  and printed with pprint as GHC prints it.  GHC.Lexeme and GHC.Show
  (showMultiLineString and the other helpers) are new.
- deriving Lift (DeriveLift), with GHC's global names for the built-in
  constructors.
- Data.Typeable's TyCon knows its module (tyConModule, tyConPackage), so
  two types of one name from different modules differ.
- StandaloneDeriving of a built-in type: deriving instance ... => C (a, b).
- hiding (T) hides the type or class T (and a constructor T), not its
  constructors or methods, as the Report says; T(..) hides them all.
- doc/PACKAGES.md: how to run a program, build an executable, and build
  a cabal project with Hackage dependencies through mcabal.
- --haskell2010 and --modern-prelude given first select the Haskell 98
  image, as --ghc2021 does (they read the file as Haskell 1.2 before).
- Data.Data is base's: the class with gfoldl, gunfold, toConstr,
  dataTypeOf, dataCast1/2 and the gmap family; Constr, DataType and
  their functions; instances for base's types.  deriving Data writes the
  instance as GHC does (an empty one, as before, when a field's type has
  no Data instance).  Data.Typeable has gcast1 and gcast2.
- A forall in an arrow's result floats to the top (k :: Int -> forall a.
  Show a => a -> String), as in GHC.
- A local signature that mentions a scoped type variable generalizes its
  own variables, so a recursive use is polymorphic (SYB's everywhere and
  everything, with the function passed to gmapT or gmapQ).
- A class method with a rank-n argument (comonad's cohoist).
- Data.Semigroup: Functor, Foldable, Traversable for Arg; Bifunctor,
  Bifoldable, Bitraversable for Arg; Foldable, Traversable, Applicative
  and Monad for Min, Max, First, Last.  Control.Arrow: leftApp,
  ArrowMonad, Kleisli's Functor through MonadPlus.  comonad builds.
- An INLINE function that leads back to itself (a multi-parameter
  instance's method calling itself through its own dictionary, as
  indexed-traversable's FunctorWithIndex [Int] Tree) is a loop breaker,
  as in GHC; the optimizer unrolled it until memory ran out.
  indexed-traversable builds.  YALE_HASKELL_DEBUG=1 prints a backtrace
  when the stack or heap runs out.
- The lazy ByteString is its own type, as in bytestring (a newtype over
  the strict one), so a program may give instances for both;
  Data.ByteString.Lazy and .Lazy.Char8 are generated over it
  (tools/gen/lazy-bytestring.py), with bytestring's Int64 counts.
  Builder's toLazyByteString and lazyByteString use it; Parsec has
  Stream instances for lazy ByteString and lazy Text.
- base's Functor, Applicative and Monad instances for Dual, Sum,
  Product, First and Last; Proxy's Functor, Applicative, Alternative,
  Monad, Foldable, Traversable, Semigroup and Monoid; Contravariant for
  Reverse, Compose, Product and Sum.

- An expression annotation with an explicit forall that also mentions a
  variable scoped from an instance head now scopes its own variables
  over the expression (distributive's `coerce (fmap :: ...) :: forall
  a b f. ...`).
- transformers' instance contexts: Functor for ReaderT, StateT,
  WriterT, RWST, ExceptT and MaybeT needs only `Functor m`; ReaderT's
  Applicative and Alternative need `Applicative m` and `Alternative m`.

- A type family whose result is a type constructor may be applied to
  more arguments than it has (`Rep1 f a`, `F x Int` with `type instance
  F X = Maybe`); an equation's right-hand side may be a partial
  application.

- Type families: a constraint on a family application in a signature
  (`Size (Rep a) =>`) is kept and answers uses at that type; `h b` and
  an over-applied family application that does not reduce (`Rep1 g a`)
  unify as applications (`h` is `Rep1 g`); a family's arity is its
  declared one (not that of its first use, nor counting the arrows of
  its result kind); an equation's left-hand side may name a type
  constructor unapplied (`type R1 Box = Par`).
- Foreign.Ptr's IntPtr and WordPtr are newtypes, as in base.
- Foreign.C.Types' types are newtypes, as in the Report and base (they
  were synonyms of the Data.Int and Data.Word types), so a program may
  give instances for CInt and Int32 both; CBool, CUSeconds and
  CSUSeconds are new.  The FFI passes them as the underlying types.
  System.Posix.Types' Fd is over CInt.

- A multi-parameter instance's types may be any types
  (FlexibleInstances: `instance FoldableWithIndex [Int] Tree`).
- Data.Tuple's Solo (MkSolo, the pattern Solo, getSolo) with base's
  instances.

- Control.Applicative has ZipList, WrappedArrow and asum, and exports
  liftA2 as Applicative's method.

- Yale Haskell's containers library is containers 0.8.1, its source
  unchanged (tools/gen/import-containers.py; it was nhc98's 0.3 port):
  the whole modern API of Data.Map, IntMap, Set, IntSet, Sequence (with
  its pattern synonyms), Tree and Graph, the Merge modules and
  Data.Containers.ListUtils.  mapcount runs at 1.7x GHC -O2 (was 2.1x).
- Array has base's Foldable and Traversable instances, and, as in base,
  no datatype context (the Report's has `Ix a`).
- The real containers 0.8.1 compiles and runs unchanged (with
  DEFINE_PATTERN_SYNONYMS), which brought these fixes:
  - `module Prelude` in an export list re-exports base's Prelude with
    `--modern-prelude` (PreludeModern's names too), and not Ix, which
    neither the Report's nor base's Prelude exports;
  - `C(..)` re-exports the members of C in scope (it stopped at the
    first member not in scope);
  - `import M hiding (x)` hides x wherever M exports it, as a class
    method too, and for every group that has it;
  - in `--modern-prelude`, `Prelude.foldr` and the other Foldable names
    are Foldable's when qualified too;
  - `(<$)` is a Functor method, as in base (not exported by the Haskell
    98 Prelude);
  - pattern synonyms: operators (`pattern (:<|) :: ...`, `pattern x :<|
    xs <- ...` with an infix builder clause), their fixities, use as
    infix patterns, and bundling with a type in export lists (`Seq
    (Empty, (:<|), (:|>))`, `T (.., P)`), so importing `T(..)` brings
    them;
  - Data.Semigroup's stimesIdempotent(Monoid); Control.DeepSeq's
    NFData1 and NFData2, and NFData for the sized integers, Ratio,
    Complex, NonEmpty, Identity, Const and Proxy; Read1 NonEmpty.

## 3.0.15.0 (2026-10-17)

- Read has base's `readPrec` and `readListPrec` methods: an instance
  defines `readsPrec` or `readPrec`.  ReadPrec is a reader given the
  precedence (Int -> ReadS a, PreludeCore); Text.ParserCombinators
  .ReadPrec's operations are over it.  The Haskell 98 Prelude does not
  export these names (a program may still define its own).  Text.Read
  exports them with `Lexeme(..)`, `lexP`, `parens`,
  `readListPrecDefault`; new modules GHC.Read (`paren`, `list`,
  `expectP`, `choose`, `readField`, ...) and Text.Read.Lex.
- `Q.T(..)` in an export list (T imported qualified as Q) exports the
  constructors in scope as Q.C; it was reported as not exported.

## 3.0.14.0 (2026-10-17)

- base's Functor, Applicative, Monad, Foldable and Traversable
  instances for Complex (with `--modern-prelude`), and Contravariant
  Proxy.

## 3.0.13.0 (2026-10-17)

- `deriving Generic1` makes the instance for the type constructor
  (`Generic1 (T a)` for `T a b`), as GHC; it was for the whole type.
- Data.Monoid's Alt and Ap; Control.Monad.Zip.

## 3.0.12.0 (2026-10-17)

- `yale-haskell build` failed about one time in five with a memory
  fault while saving (SBCL on macOS, after a thread with a large stack).
  It now compiles in one process and saves in a second that never has
  one (src/cli/cli.lisp).
- Two modules imported qualified under one name that both export x:
  only a use of the qualified x is an error (Haskell 98 5.5.2); the
  imports were rejected.
- `(:*:)(..)` and other operator type constructors in import and export
  lists.
- GHC.Generics has the representation types (U1, Par1, K1, M1, :+:,
  :*:, :.:, ...) and Rep; derived Generic instances are still empty.
- Data.Functor.Reverse.
- MicroCabal backend: `tools/microcabal/patches/NAME.patch` is applied
  to a package's staged sources (tagged's Proxy comes only from a
  GHC-only import).  Defining `__GLASGOW_HASKELL__` for every package
  was measured and builds fewer packages (11 against 13 of 43), so it
  stays off.

## 3.0.11.0 (2026-10-17)

- Complex as in base: no datatype context, and `mkPolar` and `cis` need
  only Floating, `conjugate` Num, `realPart` and `imagPart` nothing
  (colour's `okLCh :: Floating a => ...` was "too general").
- A multi-parameter superclass (`class HasSetter t b => HasUpdate t a
  b`) crashed the compiler; it is accepted and dropped (multi-parameter
  classes have no superclasses here).

## 3.0.10.0 (2026-10-17)

- Foldable has base's `fold` and `foldMap'` methods (Data.Foldable
  exports them; the Prelude does not, as base's does not).  An instance
  defining `fold` (tagged) was an error.
- New modules: Data.Functor.Compose, Data.Functor.Product,
  Data.Functor.Sum, Control.Monad.ST.Lazy.Unsafe.

## 3.0.9.0 (2026-10-17)

- New modules: Data.Bifoldable1, Data.Functor.Contravariant,
  Control.Monad.Trans.Select; Control.Concurrent's forkOSWithUnmask and
  forkOnWithUnmask, and rank-2 forkIOWithUnmask.

## 3.0.8.0 (2026-10-17)

- Layout (Haskell 98 report 10.3): a declaration block (`where`, `let`,
  a class or instance body) whose first token is not indented past the
  enclosing block is empty.  `instance C T where` followed by a
  top-level declaration took that declaration as a method.
- Exceptions of a program's own types: `instance Exception T` with the
  default methods, thrown and caught by type (Exception has base's
  Typeable superclass, and the value travels as a Dynamic).
  `Handler` and `catches`, `catchJust`, `handleJust`, `tryJust`,
  `AsyncException`, `AssertionFailed`, rank-2 `mask`.  A superclass
  dictionary of a built-in Typeable instance was the bare builder.
- With `--modern-prelude`, `import Prelude (x, y)` limits base's Prelude
  names (PreludeModern) to the list too, and may name them (`Monoid`,
  `<>`); a module could not define its own `<>`.
- An instance whose equality constraints make its head non-linear
  (`instance (a ~ b) => Each (a, b) ...`) is accepted; an equality in a
  signature with other constraints crashed the compiler.
- New modules: Data.Foldable1, Control.Monad.Trans.Identity,
  Control.Monad.Trans.Accum.

## 3.0.7.0 (2026-10-17)

- An export list may name an entity by a qualified name (`module M
  (C.choice) where import qualified A as C`); it is exported under its
  own name, as Haskell 98 5.2 says.  It was not exported.
- Type synonyms for polytypes (`type Lens s t a b = forall f. Functor f
  => ...`) in signatures: the forall and its context are lifted to the
  signature (it crashed the type checker).
- New modules: Data.Bifoldable, Data.Bitraversable, Data.Functor.Constant
  and Control.Applicative.Lift (transformers), Foreign.C.ConstPtr,
  GHC.List, GHC.Arr, Control.Monad.ST.Unsafe, Data.ByteString.Short.

## 3.0.6.0 (2026-10-17)

From the Hackage survey (doc/plans/MICROCABAL.md):

- `module M () where`: an empty export list exports only instances (it
  did not parse).
- `{-# INLINE [0] f #-}`, `[~1]` and `CONLIKE`: GHC's phase control is
  accepted and ignored.
- Nullary constraints: `HasCallStack =>`, and any synonym of `()` used
  as a constraint (`type Partial = HasCallStack`), mean no constraint.
- Equality constraints in signatures, `(a ~ b, C a) => ...`: a type
  variable equal to a type is replaced by it (an equality between two
  other types is dropped).  In an instance context too: `instance a ~ Char =>
  IsString (W [a])` is the instance for `W [Char]`.
- New modules: GHC.Stack (empty call stacks), Data.Functor.Classes
  (Eq1, Ord1, Show1, Read1 and the binary classes, with base's ReadS
  methods).
- `liftA2` is an Applicative method, as in base (an instance may define
  it instead of `<*>`); Bifunctor instances for Const and 3- and 4-tuples;
  Text.Read exports Read; Data.Coerce exports Coercible.

## 3.0.5.0 (2026-10-17)

- `yale-haskell build FILE [-o EXE]`: a standalone executable (the image
  with the program loaded, saved by SBCL) that runs Main.main with all
  its arguments.  MicroCabal's Yale backend builds packages' executables
  with it: alex 3.5.4.2 builds from Hackage and generates the same
  scanners as a GHC-built alex on its 46 test grammars.
- A program whose stdout reader goes away (`prog | head`) fails with an
  IOError `<stdout>: hPutChar: failed (Broken pipe)`, status 1, as GHC's
  does, instead of a Lisp message; a broken pipe at the final flush
  exits 141 quietly.
- `import M (pattern C)` for a data constructor C (GHC); `import
  GHC.Exts (Int(I#))`: GHC.Exts exports Int, Word, Char, Double, Float,
  and a boxing constructor in an import list is accepted.
- DatatypeContexts, part of GHC's Haskell2010 and Haskell98 languages:
  a datatype context is accepted when it is on.
- `#include "MachDeps.h"` and `"ghcconfig.h"` find stand-ins for GHC's
  headers in `$HASKELL_LIBRARY/include`.
- A local binding without a signature whose class constraints are on an
  undecided type family application (`Ord (Item l)` under
  OverloadedLists) is not generalized over its type variables; it
  failed with an internal error ("Type checker screwed a method
  placeholder").
- MicroCabal backend: `$YALE_CPP_OPTIONS` adds CPP options to every
  package (`-D__GLASGOW_HASKELL__=906` for code that insists on GHC).

## 3.0.4.0 (2026-10-17)

- `--ghc2021` and `--ghc2024`: GHC's language standards, their
  extensions on in every module, with `--modern-prelude`.  `-X NAME`
  (`--extension`) turns on an extension in every module.
- A language name in a LANGUAGE pragma or a package's default-language
  (GHC2021, GHC2024, Haskell2010, Haskell98) stands for its extensions,
  and `NoNAME` turns an extension off.

## 3.0.3.0 (2026-10-17)

- DataKinds type-level lists: `'[]`, `'[a]`, `[a, b]`, `t ': ts` (and
  `t : ts`), as the empty types PromotedNil and PromotedCons
  (parser/type-parser.mumble).
- Kind-annotated class parameters after the first,
  `class C (n :: Nat) (ts :: [Type]) r`.
- ScopedTypeVariables in multi-parameter instances: the head's type
  variables scope over the methods, also when named like the class's
  (class variables are now substituted simultaneously).
- AllowAmbiguousTypes: a method whose type mentions none of the class's
  variables (`name :: String` in `class Name a b`), chosen by type
  applications; a type variable only a constraint mentions is shared by
  the binding's body, its signature check and its dictionary, and an
  instance's dictionary binds it from the instance head.
- hlist.hs (heterogeneous lists with GADTs, DataKinds, a closed type
  family, fundeps and type applications) runs: tests/haskell98/language/
  hlist.hs.

## 3.0.2.0 (2026-10-17)

- MicroCabal backend (tools/microcabal/): `tools/microcabal/mcabal
  install PKG` fetches a Hackage package (Stackage's versions) and
  installs it, with `-r` its dependencies, into a package database that
  `--package-db` reads.  The backend and its patch to MicroCabal live
  here; the clone in ref/MicroCabal is not changed.
  `tools/microcabal/hackage-survey.sh` tries 43 popular libraries: 2
  build so far, and doc/plans/MICROCABAL.md lists what stops the rest.

## 3.0.1.1 (2026-10-17)

- `--help`, `--version` and `--numeric-version` crashed after printing
  (a memory fault, status 1) with a program stack of 64 MB or more, the
  default 512 included: an exit from the worker thread now flushes the
  output and exits at once (src/cli/cli.lisp).  `make test` checks the
  three options' exit status.

## 3.0.1.0 (2026-10-17)

- Module search path: `-i DIR` (repeatable) and `$YALE_HASKELL_PATH`.
- Installed packages: `--package-db DIR` (and `$YALE_HASKELL_PACKAGE_DB`)
  names directories of packages (`NAME-VERSION/src`, `include`,
  `yale-package`); a package's modules are found, compiled with its own
  default extensions, cpp-options and include-dirs, and its version
  answers `MIN_VERSION_name` (src/compiler/csys/packages.mumble).
- `--numeric-version`.
- The typed core (`--emit typed`), from before the version was
  declared, is in this release too.

## 3.0.0 (2026-10-17)

The revival of Y2.0.5 (1994) as a Haskell 98 / Haskell 2010 compiler on
SBCL, declared 3.0.0.  It covers the work recorded in doc/REVIVAL-PLAN.md
and doc/plans/: Haskell 98 and 2010 conformance (nofib 69 + 40 programs),
around 100 GHC extensions (tools/conformance/extensions.py: 101 of 104),
the modern base libraries (Applicative/Monad, Foldable/Traversable,
mtl, containers, text, bytestring and more), the GRIN back end and the
optimizations of bench/RESULTS.md, the FFI, the interactive system, a
unit cache, and real programs compiled unchanged (cubicaltt, happy,
darcs, xmonad's core, husk, optparse-applicative's tests).
