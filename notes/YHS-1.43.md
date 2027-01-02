# YHS-1.43: the Elm compiler, and bytes

The Elm compiler (elm/compiler 0.19.1: 35,700 lines, its command line included) compiles and runs.  It reads and writes
its packages' interfaces with `binary`, keeps names in byte arrays and takes ByteStrings apart by their address, so it
showed where each of these went byte by byte through lists.

- **binary 0.8.9.1** is a port of the package itself now (`Data/Binary/Get/Internal`, `Class`, `Generic`,
  `FloatCast`), in place of a small one: `runGetIncremental`, `isolate`, `label`, `lookAheadM`, the messages and offsets
  of errors, and its instances.  `Data/LICENSE.binary` is its licence.  A parser gets the bytes that it asked for, not
  all that are left (`unsafeReadN`), since taking an address copies.
- **Builders** write into a buffer of the runtime (`buffer` in text-runtime.lisp), which becomes the chunks of the lazy
  ByteString; they were lists of bytes.  `flush` ends a chunk.
- **Memory of small pieces** (`mallocForeignPtrBytes`, `newByteArray#`) is cut from blocks of 64 KB, each freed when none
  of its pieces is reachable.  Each piece had a `malloc` and a finalizer of the host's collector, which took most of the
  time of a program that makes many.  As in GHC, such a small array is not pinned.  A `ForeignPtr` registers with the
  collector at its first finalizer.
- Between memory and packed strings bytes are copied by loops of the runtime (`packCStringLen`, `useAsCString`, the `BS`
  and `SBS` patterns).
- **Mended:** `hGetBuf` and `hPutBuf` on a handle with a text encoding moved characters, not bytes; `unsafeInterleaveIO`
  worked out its action at once (`unsafeInterleaveIO undefined` was an error at that point).
- `GHC.IO.Handle` has the rest of its exports.

Plain Common Lisp and CFFI throughout; the finalizers of ECL and others go by trivial-garbage where the host has none.

## Measured (SBCL 2.6.10, GHC 9.4.7 with -O1)

Elm, GHC's build beside Yale Haskell's, each example alone with its packages' interfaces already made:

| | |
|---|---|
| elm-lang.org's 27 examples, 6 of them drawing in WebGL or with elm-playground | the same JavaScript, byte for byte |
| 193 wrong programs made from them by a script | the same messages |
| 104 programs of its packages' examples, its site and TodoMVC (12 compile with the packages here) | the same |
| `elm make` of one example | 0.52 s; 6.7 s before the work on memory; GHC's 0.19 s |
| the 26 packages from their sources, and one example | 3.8 s; 5.9 s with the first step alone; GHC's 2.4 s |

`encode` and `decode` of a list of 100,000 and a map of 20,000 (three runs): 0.14 s, 0.47 before.

Elm's sources are not in this repository.  To build it here: three files patched for GHC 9.4's `Word8#`, and small
stand-ins for the packages for archives, HTTP, hashes and file locks.
