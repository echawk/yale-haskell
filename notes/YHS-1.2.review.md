# Review: YHS-1.2 — Safe prelude image and full safe run

- **Verdict:** approve
- **Reviewer:** Claude (the session that also finished the ticket, so not an independent reader)
- **Date:** 2026-12-22
- **Commit reviewed:** `c68e0dc`

## Verification
```sh
git clone . gate && cp -r <libraries> gate/ocicl    # a clean clone of ng with every ticket of this batch merged
scripts/check.sh -j 4 -t 200                        # as an ordinary user, empty unit cache
```
haskell98: 937 passed, 0 failed. haskell-1.2: 28 passed. embed: 2 passed (counts include the runner's probes). Ratchet: 0 raised. shellcheck: clean. liquid: only `fq/pos/bool03.fq` fails, as before, with Ubuntu's Z3 4.8.12.

**Default build unchanged:** the same comparison of emitted Lisp, 1,959 lines, no difference.

**The checks work:** each kind was tried with a program that breaks the rule on purpose: a wrong type, a thunk taken apart, and a byte array read past its end. The usual build prints a wrong number for the last; the safe one names the bytes.

**Suite in the safe build:** 933 of 934, and the one failure is from running as root (`notes/YHS-1.2/findings.md`). That run was before this batch was merged together.

## Required changes
None.

## Roadmap amendments
None.
