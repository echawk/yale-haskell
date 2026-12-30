# YHS-1.16: review

Reviewer: Claude (the session that also wrote the ticket, so not an independent
reader).

- `throwto002`: 114 of 114 runs finish with the first part (15 of 40 did not in
  YHS-1.14, under the same 12 s limit; the 90 last runs three at a time, 25 s).
- `lib/throwto-each-other`: 16 of 16 runs right; YHS-1.14 hung in 2 of 6.
- haskell98: 1,200 of 1,201 as root, where `system/directory` fails as always.
- Speed, three rounds each, YHS-1.14 then this: `modifyMVar_` 200,000 times with four
  threads that fill maps 2.09 and 1.27 s; two threads that only evaluate lazy values
  0.98 and 1.01 s, which is within the runs' spread (0.93 to 1.06 s).

Read: the order in `evaluate-claimed-thunk`.  The claim holds the code before the
thunk is on the trail, and the moment ends after both, so an exception raised at
its end finds a thunk that can be put back.  At the other end the marker is
stored before the moment is over.
