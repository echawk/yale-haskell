# YHS-3.11 to YHS-3.14 — Missing features: Template Haskell, records, types, syntax

- **Status:** done
- **Branches:** ticket/YHS-3.11-th, ticket/YHS-3.12-records (on top of it; holds 3.13 and 3.14 too)
- **Builder:** Claude
- **Date:** 2026-12-24

Small programs, one per feature, were run through GHC 9.4.7 (`-XGHC2021`) and here; of the first 21, 5 gave GHC's output.  Now all do but one, a page of `pprint` output: fresh names of a quote's own declarations, the kinds in a reified type, and the module names of GHC 9.14.

## What changed

**YHS-3.11, Template Haskell** (`src/compiler/th/`, `derived/lift.mumble`)
- `[d| |]` takes classes, type families, GADTs, contexts, foralls, bangs, fixities, deriving strategies and standalone deriving; `[| |]` record construction and update, type applications, and sections and operators as written.
- A splice names the variables around it (`$(varE 'x)` with `x` a parameter): `*splice-locals*` in `prec/scope.mumble`.
- `reify`: contexts and foralls of methods, infix, existential and GADT constructors, names resolved to the entity.
- Names print with their defining module, `GHC.Internal.Types.Bool` (`*ghc-name-modules*`; GHC 9.14 puts the modules that 9.4 calls `GHC.Types` and so on under `GHC.Internal`; the module of each name was checked with `nameModule` in GHC 9.4.7).  Ten expected outputs under `th/` changed with it.
- `tdecl/instance.mumble`: a `Typeable` superclass of an instance at an applied type lost the type's arguments.

**YHS-3.12, records** (`parser/module-parser.mumble`, `tdecl/alg-syn.mumble`, `type/mp-classes.mumble`)
- `HasField` is solved on demand; `e.f` is `getField @"f" e`.
- An update of a field that several types have goes through a generated class `SetField%f`.

**YHS-3.13, types** (`type/`, `tdecl/`, `util/type-utils.mumble`)
- Classes without parameters (two hidden variables stand in); `NoStarIsType`; built-in families on type literals; repeated variables in family equations; constraint families named by a kind signature, and given ones refined by a GADT match; patterns that bind polymorphic parts.

**YHS-3.14, syntax** (`parser/exp-parser.mumble`, `prec/scope.mumble`, `type/default.mumble`)
- `proc`: `case`, lambda, `rec`, banana brackets, control operators, shadowing.  OverloadedLists patterns and ranges.  RebindableSyntax `do` and numeric literals.  ExtendedDefaultRules.  Several underscores in a number.  `Strict` leaves a binding with a context lazy (it stopped the compiler).

## Second round: what GHC's own programs showed

The testsuite's `rebindable`, `overloadedrecflds`, `overloadedlists`, `qualifieddo` and `th` programs were then run one by one, and their causes fixed:
- **Names.** `prelude-names-last?` (`top/symbol-table.mumble`): under NoImplicitPrelude the Prelude's names come after the program's.  `*ix-core-names*` holds the core names base's Prelude does not export.
- **Rebinding.** `rebindable-var`, `rebound-literal-pat`, `plus-k-pattern`: the names in scope, for each construct.  `*rec-qualifier*` for `M.do`'s `rec`.
- **Records.** `renamed-field-name` in import and export lists; `gadt-field-selector-type`; `overloaded-field-update`.
- **Instances.** `general-types` on an instance: `instance (c ~ Char) => K x [c]` matches at `[c]` and then unifies.
- **Classes.** `rewrite-operator-class-head`, `operator-assertion-ahead?` for operators.
- **Bindings.** NoMonomorphismRestriction in `type/pattern-binding.mumble`.
- **Template Haskell.** The quotes named in the plan; `visibleBinders`, `unresolvedOp`, `resolvedOperand` in `YaleSplice.hs`; a mark in `Ppr.hs` for unresolved type operators, which `pprint` itself puts in parentheses.
- **Literals.** The file's own `Haskell2010` pragma; `-0`; `-1#`; underscores in hexadecimal and exponents; MultilineStrings' rules.

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Each feature has a test whose output is GHC's | yes | the new tests under `th/`, `language/`, `modules/`, `lib/`; outputs from GHC 9.4.7 |
| 2 | Nothing that passed fails | yes | see the review |

## Known gaps / follow-ups
- Quotes of pattern synonyms are refused with a message.
- NoMonomorphismRestriction leaves pattern bindings `(x, y) = e` restricted.
- `pprint` of a quoted declaration shows plain names where GHC shows fresh ones (`T_0`).
- Two compilers started at once that both compile the same library unit for the first time can stop with "compilation unit aborted"; the next run works.
- `r {f = x}` for a field of several types needs the type of `r` where it stands.
- A program's own module named like a Haskell 98 library module (`Ix`) is "defined more than once".
- `mdo` under `Strict`: GHC's strict `let` makes some loops fail that run here.
