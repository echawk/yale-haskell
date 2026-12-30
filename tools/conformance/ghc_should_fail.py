#!/usr/bin/env python3
"""Wrong programs that the compiler accepts: GHC's should_fail tests.
With --right, right programs that it refuses: GHC's should_compile tests.

    tools/conformance/ghc_should_fail.py [-j N] [-t SECS] [--right] [DIR ...]

Each .hs file of the should_fail directories DIR (default: typecheck)
of the vendored GHC test suite is compiled, without being run, by
bin/yale-haskell and checked by the GHC that is installed.  Of the files that
this GHC rejects, those that the compiler accepts are listed, with what GHC
says of them: each is a mistake that a program's author is not told of.
With --right the files are the should_compile directories', and those that GHC
accepts and the compiler does not are listed, with what the compiler says.
Results: build/conformance/ghc-should-fail/results.tsv, ghc-should-compile.

Many of these need kinds, unlifted types or extensions that the compiler does
not have, so the count is one to bring down, not one that should be zero.
"""

import argparse
import concurrent.futures
import glob
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TESTS = os.path.join(ROOT, 'ref', 'ghc-testsuite', 'testsuite', 'tests')
CRASH = re.compile(r'CORRUPTION|debugger|is not of type|Internal error')


def run(cmd, cwd, limit):
    try:
        p = subprocess.run(cmd, cwd=cwd, stdin=subprocess.DEVNULL,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           timeout=limit)
        return p.returncode, p.stdout.decode('utf8', 'replace')
    except subprocess.TimeoutExpired:
        return None, ''


def check(path, args):
    cwd, name = os.path.split(path)
    with tempfile.TemporaryDirectory() as out:
        ghc, said = run(['ghc', '-v0', '-fno-code', '-XGHC2021', '-outputdir', out,
                         '+RTS', '-M1500m', '-RTS', name], cwd, 60)
    yale, text = run([os.path.join(ROOT, 'bin', 'yale-haskell'), 'compile',
                      '--ghc2021', name], cwd, args.timeout)
    m = re.search(r'error:\s*(?:\[.*\])?\s*(.*)', said)
    status = ('CRASH' if CRASH.search(text) else 'TIMEOUT' if yale is None
              else 'ACCEPTED' if yale == 0 else 'REJECTED')
    if ghc:
        why = m.group(1).strip() if m else ''
    else:
        why = first_error(text)
    return (os.path.relpath(path, TESTS), 'rejected' if ghc else 'accepted',
            status, why)


def first_error(text):
    """The first error of the compiler's messages: [CODE] and its text."""
    lines = text.split('\n')
    for i, line in enumerate(lines):
        if 'error: [' in line or CRASH.search(line):
            code = line[line.find('['):] if 'error: [' in line else line
            return ' '.join([code] + [l.strip() for l in lines[i + 1:i + 3]])
    return ''


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('-j', type=int, default=4)
    ap.add_argument('-t', '--timeout', type=float, default=30)
    ap.add_argument('--right', action='store_true',
                    help='should_compile: right programs refused')
    ap.add_argument('dirs', nargs='*', default=['typecheck'])
    args = ap.parse_args()
    kind = 'should_compile' if args.right else 'should_fail'
    files = [f for d in args.dirs
             for f in sorted(glob.glob(os.path.join(TESTS, d, kind, '*.hs')))]
    if not files:
        sys.exit('no ' + kind + ' tests in ' + ' '.join(args.dirs)
                 + ' (see ref/README.md)')
    outdir = os.path.join(ROOT, 'build', 'conformance',
                          'ghc-' + kind.replace('_', '-'))
    os.makedirs(outdir, exist_ok=True)
    counts = {}
    with concurrent.futures.ThreadPoolExecutor(args.j) as ex, \
            open(os.path.join(outdir, 'results.tsv'), 'w') as out:
        for row in ex.map(lambda f: check(f, args), files):
            out.write('\t'.join(row) + '\n')
            counts[row[1:3]] = counts.get(row[1:3], 0) + 1
            if (row[1:3] != ('accepted', 'ACCEPTED') and row[1] == 'accepted'
                    if args.right else
                    row[1] == 'rejected' and row[2] != 'REJECTED'):
                print('%-9s %-50s %s' % (row[2], row[0], row[3][:90]))
    bad = sum(n for (g, _), n in counts.items() if g == 'rejected')
    print('GHC rejects %d of %d; of those: %s' % (
        bad, len(files), ', '.join('%d %s' % (n, y.lower())
                                   for (g, y), n in sorted(counts.items())
                                   if g == 'rejected')))
    wrong = [n for (g, y), n in counts.items() if g == 'accepted' and y != 'ACCEPTED']
    print('GHC accepts %d; not accepted here: %d' % (len(files) - bad, sum(wrong)))


if __name__ == '__main__':
    main()
