# Review of YHS-1.23

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- Two of these gave wrong values without a word (a type of constructors with dictionaries only, and a
  constraint used outside its match), so they were tried in more forms than the tests hold.
- A program that relied on the second was wrong, and is refused now with the name of the constraint.

Accepted.
