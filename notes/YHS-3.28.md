# YHS-3.28 — the Bluespec compiler, text encodings, and Unicode character tests

- **Status:** done
- **Branch:** ticket/YHS-3.28-bluespec
- **Builder:** Claude
- **Date:** 2026-12-30

## The program

bsc (B-Lang-org/bsc), the compiler of the hardware language Bluespec: about 130,000 lines of Haskell in some 260 modules, with Yices and STP reached through 188 C functions. It compiles in 4 minutes on one core, `yale-haskell build` makes one executable of it, and that compiles all 128 files of Bluespec's library.

Stand-ins, kept outside this repository: `BuildVersion` and `BuildSystem` (made by its Makefile), `Data.Generics`, `Data.List.Split` and `Control.Concurrent.MVar.Strict` (packages), and two of its modules that look into GHC's representation of numbers (`Log2`, and `RealUtil`, whose `unsafeCoerce#` of a `Double#` to a `Word64#` is `castDoubleToWord64` here). Yices is not installed; a small C library with the 70 of its functions that are used writes SMT-LIB to z3 instead.

Its test suite's expected outputs come from its GHC build. Its DejaGnu commands are run by a small script, as there is no Tcl here: notes/YHS-1.9.review.md has the counts.

## What it found

- A `case` of exactly 64 alternatives and a default, in a function so big that it is cut up (`split-case`), went on for ever: each half got the default, and counted it. `language/big-case-default`.
- A function that big is compiled without SBCL's constraint propagation. A structure test in it was then an error in SBCL (`full call to %INSTANCE-TYPEP`), because SBCL puts that transform off until after the phase it was told to leave out. The phase now happens and does nothing.
- A module found through `-i` did not find a module beside the main file, unless something else had loaded it; then a name of it that had been inlined was an internal error. The program's own directories are now searched last for every module, as GHC has one search path. `modules/search-main-dir`.
- `instance (C) T`: the class in parentheses of its own. `language/instance-paren-class`.
- `Show ClockTime`; GHC.MVar's constructor `MVar`, over the `MVar#` primops that were there. `lib/ghc-mvar`.
- Text files with bytes that are not UTF-8 were read with U+FFFD for them. GHC stops with `invalid argument (cannot decode byte sequence starting from 233)`, which bsc catches and explains. So does Yale Haskell now, for files and standard input, `String` and `Text`.

## Encodings

`hSetEncoding`, `hSetNewlineMode` and `setLocaleEncoding` did nothing. They work now: UTF-8 (with a byte order mark or without), Latin-1, `char8`, UTF-16 and UTF-32 in either order, ASCII and two code pages on SBCL; UTF-8 and Latin-1 on ECL. `mkTextEncoding` takes these names with `//IGNORE` and `//TRANSLIT`, and refuses others. `lib/handle-encodings`, expected output from GHC.

ByteStrings read from or written to a handle that is text (standard input and output, unless `hSetBinaryMode`) are bytes exactly: they went through the handle's encoding, and what was not UTF-8 became U+FFFD. 30 MB of random bytes copied from standard input to standard output are the same now.

A limit: an encoding set on standard input after something has been read from it loses what was read in advance.

`decodeUtf8`'s errors name the byte that begins the bad sequence. `lib/text-decode-errors`.

## Characters

`isUpper`, `isLower`, `isAlpha`, `isAlphaNum`, `isPrint` and `isSpace` follow the general category, as in GHC: `isPrint` was true of nearly everything, `isSpace` false of the spaces beyond Latin-1, `isAlphaNum` of digits that are not ASCII, and `isUpper` of title-case letters. The tables are the host's: Unicode 16 or so on SBCL 2.6, 14 in GHC 9.4.7. `lib/char-properties`. `language/unicode-source` expected the Haskell 98 Report's `isSpace`, which knows Latin-1 only; it expects GHC's now.

## Speed

`pack` and `unpack` of ByteStrings in one step instead of three (bench/RESULTS.md).

`YALE_HASKELL_TIME` and `YALE_HASKELL_PROFILE` report also when the program ends with `exitWith`, and the first in an executable made by `build`.
