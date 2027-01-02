# YHS-1.41: updates of large records

Compiling the Koka compiler (59,000 lines) took 93 s from an empty cache, 25 of them in the Lisp compiler on one module:
`Compile.Options` has a record of 90 fields and a table of about a hundred options, each `\b flags -> flags { f = b }`.
An update read the other 89 fields and built a node of them.

`copy-update`, a GRIN optimization, makes a node of eight fields or more, at least half of which are the same fields of
one variable of the same constructor, a copy of that variable's node with the other fields set (`grin-update`,
`update-data`).  It sees updates, and the constructor applied to another value's fields.

| | before | after |
|---|---|---|
| `Compile.Options` | 25.3 s | 3.2 s |
| Koka and the library modules it uses, from an empty cache | 93 s | 70 s |
| 90 updates of a record of 90 fields | 1.20 s | 0.07 s |

Tests (output from GHC 9.4.7): `language/large-record-updates`.
