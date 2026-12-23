# Review: YHS-3.1 — GHC-testsuite baseline and triage (with YHS-3.2)

- **Verdict:** approve
- **Reviewer:** Claude (the session that also wrote the ticket, so not an independent reader)
- **Date:** 2026-12-23
- **Commit reviewed:** `b98bee2`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with every ticket of this batch merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 950 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed. Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

The counts in `doc/harness/baselines.md` are those of `results.tsv`; the causes' counts add up to the failures left (350).

## Required changes
None. The assignment of a test to a cause was made from its error or its first differing lines, not by a fix: some will turn out to have a second cause.

## Roadmap amendments
Rows YHS-3.4a to 3.4d, 3.7 and 3.8 added to §8's milestone 3 (board only).
