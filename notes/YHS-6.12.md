# YHS-6.12 — small functions inlined more; a recursive let's strict values in the order they need each other

- **Status:** done
- **Branch:** ticket/YHS-6.12-small-functions (on YHS-3.25), its last commit with YHS-3.26
- **Builder:** Claude
- **Date:** 2026-12-29

## What is inlined

A top-level function was inlined everywhere when its body names no more than two things besides its parameters. Now eight (`*inline-allowance*` in `backend/optimize.mumble`), and its body may hold an `and` and a `let` that is not recursive; a local function keeps its allowance of four. That lets in the bind of a hand-written state or parser monad, ``m `bind` f = \s -> let (s', a) = m s in f a s'``, whose `f` is then known. From 8 to 20 little more is won, and with 30 nofib's rewrite does not compile in reasonable time. The image is 0.3 MB bigger.

## Two effects of it on specialization

nofib's sorting took 1.7 times its time at first. Both causes were there before, hidden:

- A top-level dictionary whose method was inlined into it became a structured constant of its own, and the dictionary's name an alias of that. An importing module knows a dictionary by its name, and did not specialize functions at it. A top-level value keeps its place now (`*toplevel-value*`).
- `[heapSort, insertSort, ..]` at `Ord [Char]` was hoisted as a constant list of lambdas in the first pass, and a hoisted constant is not optimized again. It waits now while a call in it may still be specialized (`specialized-later?`).

## A fault from before: strict values used too early

The strictness analysis can call a variable of a recursive `let` strict though its value needs another strict one bound further on (`fromRat`'s `scaleRat ... minExp ..`). `order-letrec-bindings` put the strict ones after the functions and thunks, but among themselves in the source's order, so a value could see a variable not yet set: NIL, and a type error at run time. More inlining made that shape common; the tests `language/specialize` and `lib/numeric` failed. Now each strict value comes after the ones it can reach, directly or through functions and thunks, unless they can reach it too. And in `backend/box.mumble` what one value of a recursive `let` forces is no longer taken as forced in the next, whose place may change; the body still has it.

## A variable that is only itself

`let a = a in [a]`, `case b of ..` with `b = c; c = b`: the optimizer followed the reference for ever, and the compiler ended with a stack overflow. It stops at one now (`alias-of-itself?`), and the program ends with `<<loop>>`. And `d = (f, 1)` where `f = snd d` was reported as a loop, which it is not: `f` is put off. A dictionary that refers to itself has this shape once its function is inlined (GHC's T6117, which failed for it).

## A field of another constructor

`case A x of { A p -> .., B _ q -> .. }` with the inliner off keeps the branch of `B` for a while, and its `q`, looked for among `A`'s fields, was NIL, on which the compiler stopped (the fuzzer's 6300/554; old). A selection is folded only from its own constructor (`selects-from?`).

## Looked at and left

sched, a program that a compiler wrote, is 9% slower: its lazy selections, inlined, make bigger thunks.

## Tests

`language/strict-letrec-order` and `language/select-in-dead-branch`, against GHC; `language/loops-reported`, in part by hand, as it says.
