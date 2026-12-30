# YHS-1.29: a dictionary that is a value

The dictionary of a class with one method and no superclass is the method itself, and dictionaries
were passed evaluated.  Where the method is no function, that computed it too early:

- `let ?x = undefined in f 4`, where `f` does not use `?x`, failed;
- so did a function with a constraint `Def a` (`class Def a where def :: a`) at a type whose
  `def` is an error, used or not;
- `class Sat a => Data a`, with `instance Default t => Sat t` and `class Data a => Default a`, needs
  the dictionary that is being made, and stopped with `<<loop>>` (GHC's T3731-short and T1735).

A parameter for such a dictionary (`value-dictionary-class?`, `mark-dictionary-variable`,
`util/type-utils.mumble`) is passed as any other argument now: evaluated early only where the
function needs it.  Dictionaries that are functions or have several parts are evaluated as before; so are
those of a class that a type variable stands for (`c a`).  A one-method class whose method is a function
defined as `undefined` still fails when it is passed.

No benchmark became slower: bench/modern's state monad, foldable, existential and textproc programs
take the same time within 5%.

Test: `language/lazy-dictionaries`.
