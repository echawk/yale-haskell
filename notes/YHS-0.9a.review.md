# Review: YHS-0.9a — Large derived records compile in seconds

- **Verdict:** approve
- **Reviewer:** Claude Opus 5.6 (the session that also finished the ticket, so not an independent reader)
- **Date:** 2026-12-22
- **Commit reviewed:** `5d51a7e`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl      # a clean clone of ng with all six tickets merged
scripts/check.sh -j 4 -t 200                          # as an ordinary user, empty unit cache
```
haskell98: 930 passed after a re-run of 3 tests that could not write files of the same name an earlier root run had left in /tmp (`927 passed, 3 failed`, then `10 passed, 0 failed` for the three and the 7 probes). haskell-1.2: 23 passed (the 20 tests and 3 probes). embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

Adversarial: records and positional constructors past the group size, a last group of one, an operator field, a recursive record, nested parentheses, text cut short at each kind of place, a lazy `show` of a record with an undefined field. All agree with GHC 9.4.7 by default, with `-O`, `--backend flic` and `-g none`.

## Required changes
None.

## Notes
An earlier attempt on this ticket (splitting functions by live variables) was measured and dropped; doc/plans/ROADMAP.md says why.

## Roadmap amendments
Row added to roadmap §8.
