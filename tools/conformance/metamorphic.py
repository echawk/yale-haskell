#!/usr/bin/env python3
"""Run test programs under every optimizer and back-end configuration: the
output must not depend on it (doc/harness/roadmap.md §7.1).

    tools/conformance/metamorphic.py [-j N] [-t SECONDS] [-v] [-c NAME]...
                                     [--passes] [--limit SECONDS] [PATH ...]

PATHs are tests (.hs files) or directories under tests/haskell98/; the
default is all of tests/haskell98.  A test is run as tests/run-tests runs it,
with its .flags, .stdin and .args, once per configuration:

    default   every optimization
    noopt     -O               the FLIC optimizer off
    flic      --backend flic   the old back end instead of GRIN
    nogrin    -g none          the GRIN optimizations off

and its exit status and stdout are compared with .exit and .stdout.  -c NAME
(repeatable) runs only the named configurations; --passes adds one more for
every single pass switched off (--optimizers -inline, -g -fold, ...).  Tests
with a .xfail, interactive sessions (.repl) and helper modules are left out.
A test that counts what a pass saves has a comment `-- metamorphic: needs
PASS' and is not run with that FLIC pass off.

A result is ok, EXIT (another exit status), STDOUT (other output), TIMEOUT,
or FLAKY: wrong once and right when run again.  A test wrong under some
configuration is a mismatch.  For each one the runner then finds, by switching
passes off (or, when it is right with everything on, back on), which pass by
name makes the difference (--no-blame leaves that out).

--limit stops starting tests after that many seconds, for a time-boxed run;
the tests not reached are counted.  The table goes to
build/conformance/metamorphic/results.tsv: test, configuration, result,
detail.  Exit status 1 if there is any mismatch.
"""
import argparse
import concurrent.futures
import os
import re
import subprocess
import sys
import threading
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'build', 'conformance', 'metamorphic')
YALE = os.path.join(ROOT, 'bin', 'yale-haskell')
BOUND = os.path.join(ROOT, 'tools', 'bound')

# The passes by name: *all-optimizers* in src/compiler/backend/optimize.mumble
# and *all-grin-optimizations* in src/compiler/grin/grin-opt.mumble (the unit
# test compares these lists with the sources).
FLIC_PASSES = ['foldr', 'inline', 'constant', 'lisp', 'arity', 'float', 'float-in', 'once']
GRIN_PASSES = ['fold', 'speculate', 'inline-eval', 'self-local', 'rep-types', 'ftype']


class Config:
    """A pipeline: the FLIC and GRIN passes that are off, and the back end."""

    def __init__(self, name, flic_off=(), grin_off=(), backend='grin'):
        self.name = name
        self.flic_off = frozenset(flic_off)
        self.grin_off = frozenset(grin_off)
        self.backend = backend

    def args(self):
        out = []
        if self.backend != 'grin':
            out += ['--backend', self.backend]
        for option, off, every in (('--optimizers', self.flic_off, FLIC_PASSES),
                                   ('--grin-optimizations', self.grin_off, GRIN_PASSES)):
            if off == set(every):
                out += [option, 'none']
            elif off:
                out += [option, ','.join('-' + p for p in every if p in off)]
        return out

    def passes_off(self):
        """The passes off that matter: GRIN's do nothing in the flic back end."""
        grin = self.grin_off if self.backend == 'grin' else ()
        return {('flic', p) for p in self.flic_off} | {('grin', p) for p in grin}

    def all_passes(self):
        out = [('flic', p) for p in FLIC_PASSES]
        if self.backend == 'grin':
            out += [('grin', p) for p in GRIN_PASSES]
        return out

    def with_off(self, off):
        """This back end with exactly the passes OFF, a set of (stage, name), off."""
        return Config(self.name, [p for s, p in off if s == 'flic'],
                      [p for s, p in off if s == 'grin'], self.backend)


CONFIGS = [
    Config('default'),
    Config('noopt', flic_off=FLIC_PASSES),
    Config('flic', backend='flic'),
    Config('nogrin', grin_off=GRIN_PASSES),
]
SINGLE_PASS_CONFIGS = (
    [Config('no-' + p, flic_off=[p]) for p in FLIC_PASSES] +
    [Config('no-grin-' + p, grin_off=[p]) for p in GRIN_PASSES])


def pass_name(p):
    return p[1] if p[0] == 'flic' else 'grin ' + p[1]


def compare(want_status, want_out, status, out):
    """(result, detail) of a run that gave STATUS and OUT.  STATUS is None for
    a timeout; WANT_OUT is None when the test has no .stdout."""
    if status is None:
        return 'TIMEOUT', ''
    if status != want_status:
        return 'EXIT', 'exit %d, expected %d' % (status, want_status)
    if want_out is not None and out != want_out:
        return 'STDOUT', first_difference(want_out, out)
    return 'ok', ''


def first_difference(want, got):
    """The first line on which two outputs (bytes) differ."""
    w = want.decode('utf-8', 'replace').split('\n')
    g = got.decode('utf-8', 'replace').split('\n')
    for i in range(max(len(w), len(g))):
        a = w[i] if i < len(w) else '<end>'
        b = g[i] if i < len(g) else '<end>'
        if a != b:
            return 'line %d: expected %.200r, got %.200r' % (i + 1, a, b)
    return 'no difference'


def blame(ok, config):
    """Which passes make the difference for a program that is wrong under
    CONFIG.  OK(config) tells whether the program is right under a config.
    The answer is a sentence naming the passes."""
    off = config.passes_off()
    candidates = [p for p in config.all_passes() if p not in off]
    guilty = [p for p in candidates if ok(config.with_off(off | {p}))]
    if guilty:
        return 'right without ' + ' or without '.join(map(pass_name, guilty))
    if candidates and ok(config.with_off(set(config.all_passes()))):
        # no single pass: a smallest set that has to be off
        needed = set(candidates)
        for p in candidates:
            if ok(config.with_off(off | (needed - {p}))):
                needed.discard(p)
        return 'right without ' + ' and '.join(
            pass_name(p) for p in candidates if p in needed)
    # a pass that is off may be what hides the fault
    hiding = [p for p in config.all_passes()
              if p in off and ok(config.with_off(off - {p}))]
    if hiding:
        return 'right with ' + ' or with '.join(map(pass_name, hiding)) + ' on'
    if off and ok(config.with_off(set())):
        return 'right with every pass on'
    return 'no pass (front end, code generator or library)'


def run_yale(args, stdin, seconds, cwd=ROOT, env=None):
    """Exit status (None: timed out), stdout and stderr of yale-haskell ARGS."""
    cmd = [BOUND, str(seconds), YALE] + args
    p = subprocess.run(cmd, stdin=stdin, stdout=subprocess.PIPE,
                       stderr=subprocess.PIPE, cwd=cwd, env=env)
    timed_out = p.returncode == 124 and b'bound: killed after' in p.stderr
    return (None if timed_out else p.returncode), p.stdout, p.stderr


def read(path, default=None):
    if not os.path.exists(path):
        return default
    with open(path, 'rb') as f:
        return f.read()


class Test:
    def __init__(self, path):
        self.path = os.path.relpath(path, ROOT)
        base = path[:-len('.hs')]
        self.want_out = read(base + '.stdout')
        digits = re.sub(rb'[^0-9]', b'', read(base + '.exit', b'0').split(b'\n')[0])
        self.want_status = int(digits or b'0')
        self.is_test = self.want_out is not None or os.path.exists(base + '.exit')
        self.xfail = os.path.exists(base + '.xfail')
        self.stdin = base + '.stdin' if os.path.exists(base + '.stdin') else os.devnull
        self.flags = self.words(base + '.flags')
        self.args = self.words(base + '.args')

    @staticmethod
    def words(path):
        # unquoted $flags in tests/run-tests: split at blanks only
        return read(path, b'').decode().split('\n')[0].split()

    def run(self, config, seconds):
        """(result, detail) under CONFIG."""
        # only library units are cached, as in tests/run-tests
        env = dict(os.environ, YALE_HASKELL_DIALECT='haskell98')
        env.setdefault('YALE_HASKELL_CACHE', 'library')
        with open(self.stdin, 'rb') as stdin:
            status, out, err = run_yale(
                self.flags + config.args() + [self.path] + self.args, stdin, seconds, env=env)
        result, detail = compare(self.want_status, self.want_out, status, out)
        if result == 'EXIT':
            lines = [s for s in err.decode('utf-8', 'replace').split('\n') if s.strip()]
            detail += ': ' + ' '.join(lines[-2:])[:200] if lines else ''
        return result, detail.replace('\t', ' ')


def find_tests(paths):
    files = []
    for p in paths:
        if os.path.isdir(p):
            for d, _, names in os.walk(p):
                files += [os.path.join(d, n) for n in names if n.endswith('.hs')]
        elif p.endswith('.hs') and os.path.exists(p):
            files.append(p)
        else:
            sys.exit('metamorphic.py: no test %s' % p)
    tests = [Test(os.path.abspath(f)) for f in sorted(files)]
    return [t for t in tests if t.is_test and not t.xfail]


def check(test, configs, seconds, with_blame):
    """The rows (test, configuration, result, detail) of one test."""
    rows = []
    for c in configs:
        result, detail = test.run(c, seconds)
        if result != 'ok':
            again, _ = test.run(c, seconds)
            if again == 'ok':
                result, detail = 'FLAKY', result + ' once: ' + detail
        rows.append([test.path, c, result, detail])
    if with_blame:
        known = {tuple(c.args()): r == 'ok' for _, c, r, _ in rows}

        def ok(config):
            key = tuple(config.args())
            if key not in known:
                known[key] = test.run(config, seconds)[0] == 'ok'
            return known[key]

        for row in rows:
            if row[2] in ('EXIT', 'STDOUT'):
                row[3] += '; ' + blame(ok, row[1])
    return [(t, c.name, r, d) for t, c, r, d in rows]


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('paths', nargs='*', metavar='PATH')
    ap.add_argument('-j', type=int, default=1, metavar='N', help='tests at once')
    ap.add_argument('-t', type=int, default=120, metavar='SECONDS', help='limit per run')
    ap.add_argument('-c', action='append', metavar='NAME', help='only this configuration')
    ap.add_argument('-v', action='store_true', help='print every test')
    ap.add_argument('--passes', action='store_true', help='also each pass off alone')
    ap.add_argument('--no-blame', action='store_true', help='do not look for the pass')
    ap.add_argument('--limit', type=int, metavar='SECONDS', help='start no test after this')
    a = ap.parse_args()

    configs = CONFIGS + (SINGLE_PASS_CONFIGS if a.passes else [])
    if a.c:
        known = {c.name: c for c in CONFIGS + SINGLE_PASS_CONFIGS}
        for name in a.c:
            if name not in known:
                sys.exit('metamorphic.py: no configuration %s (%s)' % (name, ' '.join(known)))
        configs = [known[name] for name in a.c]
    tests = find_tests(a.paths or [os.path.join(ROOT, 'tests', 'haskell98')])
    os.makedirs(OUT, exist_ok=True)
    start = time.time()
    lock = threading.Lock()
    counts, mismatched, skipped = {}, [], []

    def work(test):
        if a.limit and time.time() - start > a.limit:
            with lock:
                skipped.append(test)
            return []
        with open(test.path, encoding='utf-8', errors='replace') as f:
            needs = set(re.findall(r'^-- metamorphic: needs (\S+)', f.read(), re.M))
        rows = check(test, [c for c in configs if not needs & set(c.flic_off)],
                     a.t, not a.no_blame)
        with lock:
            bad = [r for r in rows if r[2] != 'ok']
            for r in rows:
                counts[r[2]] = counts.get(r[2], 0) + 1
            if any(r[2] != 'FLAKY' for r in bad):
                mismatched.append(test)
            for r in bad:
                print('%-8s%s [%s] %s' % (r[2], r[0], r[1], r[3]), flush=True)
            if a.v and not bad:
                print('ok      %s' % test.path, flush=True)
        return rows

    with concurrent.futures.ThreadPoolExecutor(a.j) as pool:
        rows = [r for rs in pool.map(work, tests) for r in rs]
    with open(os.path.join(OUT, 'results.tsv'), 'w', encoding='utf-8') as f:
        f.write('test\tconfiguration\tresult\tdetail\n')
        for r in rows:
            f.write('\t'.join(r) + '\n')
    print('%d tests, %d configurations: %s; %d tests with a mismatch%s (%d s)' % (
        len(tests) - len(skipped), len(configs),
        ', '.join('%d %s' % (n, k) for k, n in sorted(counts.items())),
        len(mismatched),
        ', %d not reached in %d s' % (len(skipped), a.limit) if skipped else '',
        time.time() - start))
    sys.exit(1 if mismatched else 0)


if __name__ == '__main__':
    main()
