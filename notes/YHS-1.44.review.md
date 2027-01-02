# Review of YHS-1.44

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- The whole suite ran in the image (library, modules, smoke, language, Template Haskell, messages, cache): what failed
  at first was the fault of `link-instances`, which the interactive system had too.
- Tried by hand: a library module touched after the build (compiled again, by the plain executable), no cache, another
  safety level, an empty home directory, a program's own Data.Map beside Data.Set and Data.Graph.
- An image that is older than the executable is not used.
- If saving the image fails, `make` says so; `make WARM=no` builds without.

Accepted.
