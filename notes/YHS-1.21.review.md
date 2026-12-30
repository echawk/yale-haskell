# Review of YHS-1.21

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- The rule is GHC's in outline, not in full: what it refuses, GHC refuses in every case tried (34 small
  ones, and GHC's own should_fail programs); it lets through some that GHC refuses.
- The risk is a right program refused.  Six of GHC's own were, and are accepted since YHS-1.24; the real
  programs and Agda's libraries build as before.
- Two tests of ours changed, because GHC refuses them as they were.

Accepted.
