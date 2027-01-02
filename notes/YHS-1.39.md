# YHS-1.39: real libraries and puzzle programs

Four open-source programs, with their own tests, and what they showed:

- **atp-haskell** (YHS-1.37, 1.38), **regex-tdfa**, **Earley** and **glguy's Advent of Code** (214 of its programs
  build with GHC 9.4.7 here).  212 of the 214 give GHC's output; 2017/19 differs in the program's name in a message;
  2023/21, 50 s with GHC, does not finish in 100 s.

## Arrays

- **`UArray` is a type of its own**, an array with its elements evaluated, as GHC's.  It was `Array`: `u // ies`
  through `IArray` built a thunk per element that held the old array, so a program that changes an array again and again
  kept every version (400 changes of 1.2 million elements: 84 s and out of memory, now 0.6 s).  A frozen or constructed
  array of `Bool` is a bit vector.
- `IArray` has GHC's methods (`unsafeArray`, `unsafeAt`, `unsafeReplace`, ..), exported by `Data.Array.Base`; `freeze`,
  `thaw` and the unsafe versions work between any `MArray` and any `IArray`, and share the elements only where both
  arrays hold evaluated ones or both do not.
- `UArray` has one instance, for the types an unboxed array holds (`UElt`), and a second at a type of its own (`UNone`)
  so that `IArray UArray e` stays as it is for a type variable `e`, as in GHC.  Both are overlappable: a program may have
  its own.
- `accumArray` and `accum` compute each new element there and then, as base's (since 4.9).
- `Ix` has `unsafeRangeSize`, and `GHC.Ix` `indexError`.

## Space

- Full laziness no longer shares an enumeration (`[1 ..]`) between calls: its elements are made as fast as they are
  read, and a long one stayed in memory for good (2017/17).

## Language

- View patterns in the tuples and lists of a generator or a do statement, with any expression as the function.
- `data instance T :->: x = ..`, an infix data instance; pragmas in mixed case (`{-# Inline f #-}`).
- NoMonomorphismRestriction: a pattern binding without a signature is overloaded.
- Instances that need the class at a larger type (`C (x, Bool) => C x`), constraints on variables only the context has;
  no endless superclasses.
- Families applied to more arguments than declared take them all; an argument reduced inside itself stops.
- `module M (Q.C(m), Q.T(K))`: the members may be in scope only as `Q.m`.
- A constraint the signature gives answers the same one in a local binding, though an overlappable instance is for it
  too.
- `GHC.Num` exports `GHC.Num.Integer` and `GHC.Num.Natural`; `integerGcde 0 0`.
- `-i a:b` is two directories, as GHC's (`modules/search-two-dirs`).

Tests (output from GHC 9.4.7): `lib/uarray-strict-elements`, `array-idioms`, `array-at-own-index`,
`ix-range-size-method`, `ghc-num-integer`; `language/view-patterns-in-generators`, `infix-data-instances`,
`overloaded-patterns`, `instance-from-a-larger-pair`, `instances-through-a-pair`, `families-over-applied`,
`qualified-members-exported`, `given-over-an-overlappable-instance`, `barbies-and-cofree`, `small-scheme`.
`lib/marray-other-instance` relied on `freeze` giving an `Array`, which GHC finds ambiguous: it says so now.

Left: a class's hidden methods can be defined in an instance (GHC: not a visible method).
