# YHS-3.23 — Typeable of applied variables; contexts at whole types in methods

- **Status:** done
- **Branch:** ticket/YHS-3.23-typeable-app (on YHS-3.22)
- **Builder:** Claude
- **Date:** 2026-12-29

- `Typeable (t a b)`, `t` a variable whose `Typeable` is given, needs `Typeable (t a)`, an application again: the class's instance at an application is used there too (`generate-dict-ref-1`). GHC's T25998; test `lib/typeable-applied-variable`.
- In `instance (Sat [a], Data a) => Data [a]`, with `instance Default t => Sat t` about, a method that used `Sat [a]` was refused for want of `Default a`. A method (or any binding with scoped type variables) is typed at its signature from the start, and the signature's constraints at whole types were known only when it was checked. They are there from the start now (`scoped-signature-givens`), and a type whose undecided arguments could still make it a given's is left to the dictionary's resolution (`given-type-could-match?`). Test `language/given-at-type-in-method`.

GHC's T3731-short compiles now, and loops when run: its dictionaries need each other through a superclass.
