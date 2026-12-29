# YHS-6.10 — the list monad's steps merged, and Double's methods by the host

- **Status:** done
- **Branch:** ticket/YHS-6.10-real-methods (on YHS-6.9)
- **Builder:** Claude
- **Date:** 2026-12-29

Found by reading the optimized code of nofib's slowest programs against GHC's time (cryptarithm1 and 2, mandel, integrate).

## Double and Float

`truncate`, `round`, `floor`, `ceiling` and `properFraction` went through `decodeFloat` and powers of two as Integers, and `isNaN`, `isInfinite`, `isDenormalized`, `exponent` and `scaleFloat` through the classes' defaults, the last three with a power of the radix worked out each time. They are primitives now (`whole-number`, `fraction-of` and those after them in `runtime/prims.mumble`): in portable Common Lisp (`lisp:truncate`, `lisp:round`, `lisp:decode-float`), with SBCL's bits for `exponent` and 2 ^ k. A float outside the fixnums' range, an infinity or a NaN takes the old way and gives what it gave (GHC's 2 ^ 1024). `x ^ 2` and `x ^ 3` are products where the exponent is a constant; the powers from 4 on multiply in another order in GHC with -O, and stay as they are.

`lib/float-methods` has the edges: halves, signed zeros, whole numbers past 2 ^ 53 and 2 ^ 62, denormal numbers, infinities, NaN.

## Lists

- `>>=`, `>>` and `return` of `[]` are Inline: a `do` block over lists is a `concatMap`, which is `build` and `foldr`.
- `foldr k z` goes into `seq x l` and into `if c then l else []`, what a `guard` leaves, with `z` shared; and a variable bound to a list of one constant (`return ()`) is that list.
- `primAppend`, what is left of `foldr (:)`, is worked out where the first list's end is seen (`optimize-append`).
- A small function may have an `if` in its body and still be inlined (`simple-function-body-1`), with the same allowance of two other values.
- A specialization that is used once is inlined as a program's own function is (`backend/usage.mumble`), and stays until the end, since a later pass may ask for the same one. One that calls itself is not: its calls through a dictionary become calls of it one pass later, which the lint found.
- A dictionary function stays a constructor of methods: full laziness bound `dict-C-T d` in it, and so hid the methods of every instance whose default methods need the instance itself (`Alternative (StateT s m)`) from the optimizer, and the function from the code generator's memo (`backend/float-out.mumble`).

## Passes

Two more passes before `build` and `foldr` are inlined, for what the specialized functions show each other, and after the 17th pass more, up to 34, as long as the last one changed the module's size. A sum of a list of nine elements needed them.

## Checked

`language/list-monad-fusion`, `lib/float-methods`, against GHC. The rest is in `notes/YHS-6.6.review.md`.

## After the fuzzer (2026-12-29)

The fuzzer's program 6100/493 made SBCL's compiler run out of stack (`sb-c::map-all-uses` follows a variable that is only ever set to itself): a `foldl` whose step gives back the pair it was given had become a loop passing `primSeq acc acc`. `seq x x` is `x` now ('seq-itself, `optimize-flic-app-aux`), and an argument passed on unchanged is no parameter of the loop. Test: `language/fold-same-pair`.
