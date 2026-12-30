# YHS-6.14 — compare looks at each part once

- **Status:** done
- **Branch:** ticket/YHS-3.28-bluespec (its last commits)
- **Builder:** Claude
- **Date:** 2026-12-30

Found by the Bluespec compiler (YHS-3.28): some of its inputs took minutes, nearly all of it in comparisons of expression trees.

`Ord [a]` defined `<=` and `<` only, as `x < y || (x == y && xs <= ys)`, and `compare` was the class's default, `==` and then `<=`. An element was compared up to three times. Where the element's own `==` and `<=` are made of its `compare`, as bsc's expressions are, each level of nesting multiplies that: a tree 40 lists deep never finished. A derived `Ord` was the same (`<` and `<=`, field by field), and so were the pairs' `<` and the instance of tuples of more than seven parts.

Now `compare` is what an instance has, and it stops at the first field that differs:

- lists, as GHC's: `compare` alone;
- derived: `compare`; for a type of up to three constructors also `x <= y = not (y < x)` and `x > y = y < x`, and for enumerations and newtypes the operations of the number or the field, which is what GHC derives. With NaN in a field this can be seen: `[nan] <= [nan]` is False and `(nan, 1) <= (nan, 1)` True, there and here;
- tuples: the same as derived;
- arrays and ratios: a `compare` of their own.

Haskell 1.2 has no `compare`; its derived instances are as they were.

**A wrong result fixed:** for tuples of eight parts or more, `>=` and `>` were in each other's place in the instance that the runtime builds, so that `t >= t` was False.

`language/ord-instances`, expected output from GHC.
