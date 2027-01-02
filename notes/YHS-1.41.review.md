# Review of YHS-1.41

Reviewer: Claude (the session that also wrote the ticket, so not an independent reader).

- A lazy field is copied as the thunk it is; a strict one is a value in both nodes.
- The variable is evaluated where its fields were read, before the node is built.
- Reads that nothing uses any more are dropped only when they are field reads, which have no effect.
- `--grin-optimizations -copy-update` turns it off; the IR's checks know the new node.

Accepted.
