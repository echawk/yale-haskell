# YHS-1.31: temporary directories left by another process

The code of a compiled program goes through a file in `$TMPDIR/yale-haskell-PID-codeN`.  A killed process
leaves its directory, and a later one with the same process number, run by another user, could not write
there: the program stopped with "Permission denied".  One of the test programs did so here after a
restart of the machine.

`new-temporary-directory` (`csys/compiler-driver.mumble`) takes a directory only if it made it, and
otherwise the next name.  The prompt's scratch module uses it too.

Tried with a directory of the first name in place for every process number; no test in the suite, as
a test cannot choose its process number.
