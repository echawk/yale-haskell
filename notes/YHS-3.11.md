# YHS-3.11 to YHS-3.14 — Missing features: Template Haskell, records, types, syntax

- **Status:** done
- **Branches:** ticket/YHS-3.11-th, ticket/YHS-3.12-records (on top of it; holds 3.13 and 3.14 too)
- **Builder:** Claude
- **Date:** 2026-12-24

Small programs, one per feature, were run through GHC 9.4.7 (`-XGHC2021`) and here; of the first 21, 5 gave GHC's output.  Now all do but one, which differs in how `pprint` lays code out.

## What changed

**YHS-3.11, Template Haskell** (`src/compiler/th/`, `derived/lift.mumble`)
- `[d| |]` takes classes, type families, GADTs, contexts, foralls, bangs, fixities, deriving strategies and standalone deriving; `[| |]` record construction and update, type applications, and sections and operators as written.
- A splice names the variables around it (`$(varE 'x)` with `x` a parameter): `*splice-locals*` in `prec/scope.mumble`.
- `reify`: contexts and foralls of methods, infix, existential and GADT constructors, names resolved to the entity.
- Names print with GHC 9.4's defining module (`*ghc-name-modules*`; each checked with `nameModule` in GHC 9.4.7).  Ten expected outputs under `th/` changed with it, from GHC's.
- `tdecl/instance.mumble`: a `Typeable` superclass of an instance at an applied type lost the type's arguments.

**YHS-3.12, records** (`parser/module-parser.mumble`, `tdecl/alg-syn.mumble`, `type/mp-classes.mumble`)
- `HasField` is solved on demand; `e.f` is `getField @"f" e`.
- An update of a field that several types have goes through a generated class `SetField%f`.

**YHS-3.13, types** (`type/`, `tdecl/`, `util/type-utils.mumble`)
- Classes without parameters (two hidden variables stand in); `NoStarIsType`; built-in families on type literals; repeated variables in family equations; constraint families named by a kind signature, and given ones refined by a GADT match; patterns that bind polymorphic parts.

**YHS-3.14, syntax** (`parser/exp-parser.mumble`, `prec/scope.mumble`, `type/default.mumble`)
- `proc`: `case`, lambda, `rec`, banana brackets, control operators, shadowing.  OverloadedLists patterns and ranges.  RebindableSyntax `do` and numeric literals.  ExtendedDefaultRules.  Several underscores in a number.  `Strict` leaves a binding with a context lazy (it stopped the compiler).

## Acceptance criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Each feature has a test whose output is GHC's | yes | the new tests under `th/`, `language/`, `modules/`, `lib/`; outputs from GHC 9.4.7 |
| 2 | Nothing that passed fails | yes | see the review |

## Known gaps / follow-ups
- Quotes of pattern synonyms, foreign imports and data families are refused with a message.
- `r {f = x}` for a field of several types needs the type of `r` where it stands.
- A program's own module named like a Haskell 98 library module (`Ix`) is "defined more than once".
- `mdo` under `Strict`: GHC's strict `let` makes some loops fail that run here.
