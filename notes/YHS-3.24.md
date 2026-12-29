# YHS-3.24 — type errors put off, a constraint family settled by a match, unboxed fields shown

- **Status:** done
- **Branch:** ticket/YHS-3.24-deferred-errors (on YHS-6.11)
- **Builder:** Claude
- **Date:** 2026-12-29

From the programs of GHC's testsuite that the type checker turned down.

## -fdefer-type-errors

The flag, on the command line or in an `OPTIONS_GHC` pragma, is the extension `DeferTypeErrors` here (`-fdefer-typed-holes`: `DeferTypedHoles`, for names that begin with `_`). A type error, a constraint nothing gives, and a variable that is not in scope are warnings then, and `top/errors.mumble` keeps the message (`*deferrable-errors*`, `*deferred-error*`). What has the error raises it:

- a definition with a type error becomes a value that does (`defer-definition` in `type/type-decl.mumble`): the innermost one, a `where` or `let` definition inside a function too. Other definitions see it at its signature's type, or at any type. GHC replaces the expression alone, so `(a && b, a + 1)` has a first component there and none here.
- a dictionary that nothing gives, and a variable not in scope, are expressions that do;
- a derived instance whose field lacks one keeps its methods, which the type checker finds the lack in.

`Control.Exception` knows the message by its last line, `(deferred type error)`, as it knows a failed match by its words, and gives `TypeError`.

## A constraint family under a GADT match

`g :: Needs a b => G a -> b -> ..` with `Needs T b = Show b`, matched on `Tish :: G T`: the constraint's class is known under the match only. The constraint on the signature's variable is accepted while the body is typed (`pending-placeholder-in-family?` in `type/mp-classes.mumble`), as for YHS-3.18, and the dictionary is looked for with the match's refinement, also for an instance's context (`show [x]`). One that the family does not give is reported once, never defaulted. Messages write the family's name without its internal prefix.

## Show

A derived `Show` writes a field of an unboxed type as its literal, `3#`, `2.5##`, `'x'#`, without parentheses (`show-field` in `derived/text-binary.mumble`), and the sized ones as GHC 9.12 does, `3#Int8`.

## Tests

`language/defer-type-errors`, `language/family-given-at-match`, `errors/family-given-missing`, `lib/show-unboxed`; the first, second and fourth against GHC.

GHC's testsuite: Defer01, T7023, T9497a to c, T9576, T11230, T13838, tcrun043, drvrun017, T10104.

Not done: T10284 (its expected output has the words of GHC's own message).
