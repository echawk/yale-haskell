# Review of YHS-1.26

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- A change of the strictness analysis can turn a program that ends into one that does not, so
  the rule is narrow: a value is computed early only where each branch computes it or fails.
- The wrong code it fixes was there before this ticket, and has its own test.
- An `error` in one branch may now come after another failure than GHC reports; both are allowed by
  the Report's imprecise exceptions, and none of the tests shows it.

Accepted.
