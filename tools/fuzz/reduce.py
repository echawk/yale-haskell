"""Shrink a program on which Yale Haskell and GHC differ (run calls this).

Greedy: try the changes below, biggest first, and keep one when the smaller
program still compiles under GHC and still differs under the configuration.

  - drop a print of main, a function, an instance, a class, a type or a text;
  - replace an expression by one of its parts of the same type, or by the
    simplest value of its type;
  - drop an alternative, a guard, a clause, a local declaration.

A change that makes the program ill-typed (it drops something still used) is
one GHC rejects, so nothing here checks for that.  The result is a program,
not always the smallest one, and it can show another difference than the one
found first: compare reduced.txt with report.txt.
"""
import os
import time

import oracle
from syntax import E, Reject

LIMIT = 150                     # seconds for one program


def simplest(ty):
    """The values to try instead of an expression of type TY."""
    if ty in ('Int', 'Integer'):
        return [E('lit', ty, data=v) for v in (0, 1)]
    if ty == 'Double':
        return [E('lit', ty, data=1.0)]
    if ty == 'Char':
        return [E('lit', ty, data='a')]
    if ty == 'Bool':
        return [E('con', ty, data=v) for v in ('False', 'True')]
    if ty == '()':
        return [E('con', ty, data='()')]
    if ty[0] == '[]':
        return [E('list', ty)]
    if ty[0] == 'D' and ty[1] == 'Maybe':
        return [E('con', ty, data='Nothing')]
    return []


def parts(e):
    """E's sub-expressions, nearest first."""
    out, level = [], list(e.kids)
    while level and len(out) < 40:
        out += level
        level = [k for n in level for k in n.kids]
    return out


def roots(p):
    for c in p.classes:
        for _, _, default in c.methods:
            if default:
                yield default
    for i in p.instances:
        yield from i.methods
    yield from p.funs
    yield from p.prints


def nodes(p):
    """(parent, position) of every expression, biggest first."""
    out, todo = [], list(roots(p))
    while todo:
        e = todo.pop()
        for i, k in enumerate(e.kids):
            out.append((k.size(), len(out), e, i))
            todo.append(k)
    out.sort(key=lambda x: (-x[0], x[1]))
    return [(e, i) for _, _, e, i in out]


def optional(e, i):
    """The slice of E's kids that goes when kid I is dropped, or None."""
    if e.kind == 'case' and i >= 1 and len(e.kids) > 2:
        return slice(i, i + 1)
    if e.kind == 'guards' and i % 2 == 0 and len(e.kids) > 2:
        return slice(i, i + 2)
    if e.kind in ('let', 'alt', 'clause') and i >= 1:
        return slice(i, i + 1)
    if e.kind == 'fun' and len(e.kids) > 1:
        return slice(i, i + 1)
    return None


def changes(p):
    """Functions that make P smaller; each returns one that undoes it."""
    def drop(xs, i, n=1):
        def go():
            gone = xs[i:i + n]
            del xs[i:i + n]

            def undo():
                xs[i:i] = gone
            return undo
        return go

    def put(e, i, new):
        def go():
            old = e.kids[i]
            e.kids[i] = new

            def undo():
                e.kids[i] = old
            return undo
        return go

    for xs in (p.prints, p.funs, p.instances, p.classes, p.texts, p.datas):
        for n in (8, 4, 2, 1):
            if n < len(xs) or (n == 1 and xs and xs is not p.prints):
                for i in range(len(xs) - n, -1, -n):
                    yield drop(xs, i, n)
    for e, i in nodes(p):
        k = e.kids[i]
        s = optional(e, i)
        if s:
            yield drop(e.kids, s.start, s.stop - s.start)
        if k.kind in ('alt', 'clause', 'fun', 'guards', 'val') or k.ty is None:
            continue
        size = k.size()
        if size > 1:
            for new in simplest(k.ty):
                yield put(e, i, new)
            for new in parts(k):
                if new.ty == k.ty and new.kind not in ('alt', 'clause', 'fun', 'guards', 'val'):
                    yield put(e, i, new)
        if k.kind == 'let':
            yield put(e, i, k.kids[0])


def reduce(program, config, directory, seconds, limit=LIMIT):
    """The reduced program's text, also written to DIRECTORY/reduced.hs, with
    both outputs in reduced.txt."""
    work = os.path.join(directory, 'reduce')
    os.makedirs(work, exist_ok=True)
    path = os.path.join(work, 'small.hs')
    end = time.time() + limit
    seconds = min(seconds, 20)

    def differs(text):
        want = oracle.ghc_batch([(0, text)], work, seconds)[0]
        if isinstance(want, str):
            return None
        with open(path, 'w') as f:
            f.write(text)
        kind, detail, out, _ = oracle.yale(path, config, want, seconds)
        return (want[1], out, detail) if kind in ('EXIT', 'STDOUT') else None

    best = program.text()
    answer = differs(best)
    smaller = answer is not None
    tried = {best}
    while smaller and time.time() < end:
        smaller = False
        for change in changes(program):
            if time.time() > end:
                break
            undo = change()
            try:
                text = program.text()
            except (Reject, KeyError, IndexError, AttributeError, TypeError, ValueError):
                text = None
            if text is not None and len(text) < len(best) and text not in tried:
                tried.add(text)
                got = differs(text)
                if got:
                    best, answer, smaller = text, got, True
                    break
            undo()
    with open(os.path.join(directory, 'reduced.hs'), 'w') as f:
        f.write(best)
    if answer:
        with open(os.path.join(directory, 'reduced.txt'), 'w') as f:
            f.write('[%s] %s\n--- GHC\n%s\n--- Yale Haskell\n%s\n' % (
                config.name, answer[2], *(x.decode('utf-8', 'replace') for x in answer[:2])))
    return best
