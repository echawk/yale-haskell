# YHS-1.10 — programs that the type checker should refuse

- **Status:** done
- **Branch:** ticket/YHS-1.10-escape (on YHS-6.14)
- **Builder:** Claude
- **Date:** 2026-12-30

A stand-in for syb's `everything`, written without the signature that its local function needs, compiled and then ended in a memory fault, or never. GHC refuses it. Three checks were missing, each of a type variable that has to stay one of its own; without them a value of one type could be used as another.

| what | example, accepted until now | where |
|---|---|---|
| an argument for a polytype | `h k = ap k (1, True)`, `ap :: (forall a. Show a => a -> String) -> ..`; `runST (newSTRef 0)` | `check-rigid-tyvars`, polytypes.mumble |
| a constructor's hidden type | `data D = forall a. D (a -> Int)`; `call (D f) arg = f arg` | `check-opened-tyvars`, existentials.mumble |
| a signature inside of a definition | `f x = let { g :: a -> Int; g = x } in g`, which is Haskell 98 | `check-var-signature`, type-decl.mumble |

Each looks, when the argument, match or definition has been checked, whether its variables are still variables, each its own, with no instance needed that nothing gives, and in no type of a variable from outside. Nothing is said when a GADT's constructor was matched inside: that may refine an outer variable to be the hidden type, which the types here do not show. Nor under ImpredicativeTypes, where a lambda's variable may be polymorphic; ours has one instance.

`YALE_HASKELL_RIGID=0` turns the three off, should a right program be refused: the programs here type check with them, but Agda and its libraries, which use such types more than any, have not been compiled since.

## What it found of our own

- `runSTArray` and `runSTUArray` had `ST s (STArray s i e) -> ..` as their type, without the `forall`.
- `language/rank-n-nested` had a program that GHC refuses.
- The function of a record field whose type is hidden (`boxVal` of `data Box = forall a. Show a => Box {boxVal :: a}`) had a type that let it be used as any type. It is an error at run time now; GHC refuses its use.
- The monomorphism restriction kept `s` monomorphic in `m = newSTRef 0 >>= readSTRef`, for the sake of `Monad (ST s)`, whose instance has no context; then `runST m` was refused. Such a constraint does not count now.

## How much is still let through

`tools/conformance/ghc_should_fail.py` compiles GHC's programs that should not type check. Of the 678 in typecheck/should_fail that GHC 9.4.7 refuses under GHC2021, 270 are accepted (276 before this ticket). The compiler never ended on two of the others (a type family whose equation goes on for ever; `show` at `[Num a => a]`) and stopped with a Lisp error on three (deriving for a field with a `forall`); they get a message now. Most of those want kinds, which are not checked here beyond the number of arguments of a type constructor: `f :: Maybe Maybe`, `Monad Int =>`.

## Beside it

- Instances' type variables get names (`a-i-12`) that the methods of a class loaded from the cache cannot have (`a-12`). YHS-1.9 had made the two alike, for its messages: an instance compiled again alone could be refused for a type that it had. Found before it was pushed; `tests/cache/run-tests`.
- `type instance forall a. F [a] = a`, and in data instances and closed families.
- A constraint whose class has another number of arguments (`Num => ..`) is an error; it was a crash.
- `-o /dev/null` writes to the device. As root it put a file in its place.
- `YALE_HASKELL_PROFILE` works in a built program.
