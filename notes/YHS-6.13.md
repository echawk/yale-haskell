# YHS-6.13 — values bound where they are used, and tests whose answer is known

- **Status:** done
- **Branch:** ticket/YHS-6.13-float-in
- **Builder:** Claude
- **Date:** 2026-12-30

## Float-in

`backend/float-in.mumble`, the optimizer `float-in`: GHC's `-ffloat-in`. A `let` around an `if` made a thunk for each of its values, though one branch may use them. A binding now moves to the smallest expression that holds all its uses: a branch, an argument, another binding's value. It never enters a lambda, and nothing is copied. The pass runs three passes before the optimizer's last, so that those see what is now known in the branch, and once at the end.

nofib's sched, code that a compiler wrote with a `let` of a dozen values around every function's body, allocates 7.0 GB for 13.2 and takes 0.7 of its time; mandel2 allocates half. No program allocates more than 2% more. Compiling costs some 3%.

What is cheap does not move into an argument or another value. `let xs = tail l in x : f xs` had, moved, a thunk that holds `l`, and with it the element: GHC takes a constructor's fields apart at once, and so do we by leaving the selection outside. (Without that rule cryptarithm1 grew to 1 GB of heap and took 10 times its time.)

## Known tests

In `if is-constructor/K x then a else b`, `x` is a `K` in `a` and no `K` in `b` (`*known-tags*` in `backend/optimize.mumble`): another test of `x` there folds, and so does the last constructor left. The code for `head` of a list just found not empty loses its error call. The same holds in a match's clauses after the first, and for a Boolean variable that was itself the test. cse allocates 3% less and multiplier 2%.

## Tests

`language/float-in`, against GHC. `tools/conformance/metamorphic.py` and the fuzzer have the pass as a configuration.
