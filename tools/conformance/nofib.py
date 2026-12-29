#!/usr/bin/env python3
"""Run nofib programs (ref/nofib, see ref/README.md) with Yale Haskell 98
(--modern-prelude: nofib is written for GHC's Prelude).

    tools/conformance/nofib.py [-t SECONDS] [-v] [--suite NAME]... [--try-all]
                               [PROGRAM_DIR ...]

Default: every program under ref/nofib/imaginary and ref/nofib/spectral;
--suite (repeatable) names others (real, shootout, gc).  --try-all runs
the programs SKIP would leave out (unsupported extensions or modules),
to see how they fail.
Each program is copied to build/conformance/<suite>/<name>/, its
hierarchical imports are mapped to Haskell 98 module names
(Data.List -> List, ...), and it is run with its FAST_OPTS and stdin
against <name>.faststdout (else <name>.stdout).  The result of each
program is one of: pass, WRONG (output differs), COMPILE (compile
error), RUNTIME (runtime error), TIMEOUT, SKIP (uses something Haskell
98 lacks), KNOWN (a recorded deviation, see KNOWN).  A summary and a report file build/conformance/report.txt
are written.
"""
import os, re, shlex, shutil, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
NOFIB = os.path.join(ROOT, 'ref', 'nofib')
OUT = os.path.join(ROOT, 'build', 'conformance')

# Hierarchical names the Haskell 2010 library modules (lib/haskell98/Data,
# Control, System) do not cover yet, mapped to Haskell 98 modules.
MODULE_MAP = {
    'System.CPUTime': 'CPUTime', 'System.Random': 'Random',
    'System.Time': 'Time', 'System.Locale': 'Locale',
}
# Modules Yale Haskell does not have yet: the program is skipped.
NON_H98 = re.compile(r'^>?\s*import\s+(qualified\s+)?(Control\.(Monad\.(?!Fail\b|ST\b|Trans\b|State\b|Reader\b|Writer\b|Except\b)\w+|Concurrent|Parallel|DeepSeq)|GHC\.|Text\.(?!Read\b|Printf\b|PrettyPrint\b)|System\.Mem)', re.M)
EXTENSIONS = re.compile(r'#!', re.M)
# LANGUAGE pragmas naming only these are fine (tools/conformance/extensions.py;
# Strict and StrictData are ignored: only evaluation order differs)
SUPPORTED = set('''CPP BangPatterns LambdaCase TupleSections MultiWayIf
    BinaryLiterals NumericUnderscores InstanceSigs KindSignatures
    NamedFieldPuns RecordWildCards GADTSyntax StandaloneDeriving EmptyCase
    EmptyDataDecls FlexibleInstances FlexibleContexts TypeSynonymInstances
    MultiParamTypeClasses FunctionalDependencies DeriveFunctor DeriveFoldable
    DeriveTraversable GeneralizedNewtypeDeriving ScopedTypeVariables
    TypeApplications RankNTypes ExistentialQuantification
    Strict StrictData'''.split())
LANGUAGE = re.compile(r'\{-#\s*LANGUAGE\s+([^#]*)#-\}')

def unsupported_extension(src):
    for m in LANGUAGE.finditer(src):
        for ext in re.split(r'[\s,]+', m.group(1).strip()):
            if ext and ext not in SUPPORTED:
                return 'LANGUAGE ' + ext
    m = EXTENSIONS.search(src)
    return m.group(0).strip() if m else None
# Programs compiled with -cpp (their Makefile's SRC_HC_OPTS) or this
# pragma get --cpp, as GHC preprocesses them
CPP_PRAGMA = re.compile(r'\{-#\s*LANGUAGE\s+CPP\s*#-\}')

# Programs that cannot pass for a known reason outside Haskell 98
# conformance: reported as KNOWN with the reason.
KNOWN = {
    'spectral/sphere': 'its hash relies on 64-bit Int wrap-around (H98 leaves overflow undefined; Int is the 62-bit fixnum range)',
    'shootout/fasta': 'writes through pointers into ByteString memory (Data.ByteString.Unsafe); ByteStrings are packed Lisp strings here, with no pointers',
    'shootout/k-nucleotide': 'uses ByteString internals (toForeignPtr); ByteStrings are packed Lisp strings here, with no pointers',
    'spectral/minimax': 'correct but slow: FAST_OPTS repeats the work 180000 times (~2.4 ms each here, ~7 minutes); 10 and 100 repetitions give the expected (empty) output',
    'spectral/secretary': 'Monte Carlo over Random: H98 does not fix the generator (ours is the Report/Hugs L\'Ecuyer one, GHC\'s random uses SplitMix); results agree statistically (~0.36 vs ~0.36)',
}

def read(p):
    with open(p, encoding='latin-1') as f:
        return f.read()

def makefile_var(mk, name):
    m = re.search(r'^\s*' + name + r'\s*[+:]?=\s*(.*)$', mk, re.M)
    return m.group(1).strip() if m else None

def map_imports(src):
    def sub(m):
        mod = m.group(3)
        return m.group(1) + (m.group(2) or '') + MODULE_MAP.get(mod, mod)
    return re.sub(r'^(>?\s*import\s+)(qualified\s+)?([A-Z][\w.]*)', sub, src, flags=re.M)

# bench/compare-nofib times the programs through this module: it sets MODE
# to run them at nofib's normal size, and reads what the last one ran from
# LAST: (command, directory, input file or None, program's arguments).
# YALE is the yale-haskell it runs (another build's, for a comparison).
MODE = 'fast'
YALE = os.path.join(ROOT, 'bin', 'yale-haskell')
LAST = None
LAST_STDERR = ''

def run_program(d, timeout, verbose, env=None):
    global LAST, LAST_STDERR
    LAST = None
    d = d.rstrip('/')
    name = os.path.basename(d)
    suite = os.path.basename(os.path.dirname(d))
    mk = read(os.path.join(d, 'Makefile')) if os.path.exists(os.path.join(d, 'Makefile')) else ''
    srcs = [f for f in os.listdir(d) if f.endswith(('.hs', '.lhs'))]
    main = 'Main.hs' if 'Main.hs' in srcs else ('Main.lhs' if 'Main.lhs' in srcs else None)
    expected = None
    for e in ((name + '.faststdout',) if MODE == 'fast' else ()) + (name + '.stdout',):
        if os.path.exists(os.path.join(d, e)):
            expected = os.path.join(d, e); break
    # the arguments the expected output is for: FAST_OPTS with a
    # .faststdout, NORM_OPTS with only a .stdout (gc/fulsom)
    if expected and expected.endswith('.stdout') and makefile_var(mk, 'NORM_OPTS'):
        args = makefile_var(mk, 'NORM_OPTS')
    else:
        args = (makefile_var(mk, 'FAST_OPTS') or makefile_var(mk, 'PROG_ARGS')
                or makefile_var(mk, 'NORM_OPTS') or '')
    args = shlex.split(args)   # the Makefile's quoting: ".*:..*" is one argument
    stdin_file = None
    for s_ in ((name + '.faststdin',) if MODE == 'fast' else ()) + (name + '.stdin',):
        if os.path.exists(os.path.join(d, s_)):
            stdin_file = os.path.join(d, s_); break
    if main is None:
        return 'SKIP', 'no Main'
    if MODE == 'norm' and expected is None:
        return 'SKIP', 'no expected output at the normal size'
    if expected is None:
        expected = ghc_expected(d, suite, name, main, args, stdin_file)
        if expected is None:
            return 'SKIP', 'no expected output, and GHC could not make one'
    work = os.path.join(OUT, suite, name)
    shutil.rmtree(work, ignore_errors=True)
    os.makedirs(work)
    cpp = '-cpp' in mk
    # GHC options turning on extensions become LANGUAGE pragmas
    exts = re.findall(r'-X(\w+)', mk)
    if '-fglasgow-exts' in mk:
        exts += ['MagicHash', 'UnboxedTuples', 'BangPatterns', 'RankNTypes',
                 'ExistentialQuantification', 'FlexibleInstances',
                 'MultiParamTypeClasses', 'ScopedTypeVariables']
    # (on the first line, so that line numbers do not move)
    pragma = '{-# LANGUAGE %s #-} ' % ', '.join(exts) if exts else ''
    for f in os.listdir(d):
        p = os.path.join(d, f)
        if f == 'NofibUtils.hs':
            # nofib's helper uses CPP and post-98 names: a Haskell 98 stand-in
            p = os.path.join(ROOT, 'tools', 'conformance', 'NofibUtils.hs')
            shutil.copy(p, os.path.join(work, f))
            continue
        if os.path.isdir(p):
            shutil.copytree(p, os.path.join(work, f))
            continue
        if os.path.isfile(p):
            if f.endswith(('.hs', '.lhs')):
                src = read(p)
                if NON_H98.search(src) and not TRY_ALL:
                    return 'SKIP', 'imports %s' % NON_H98.search(src).group(0).split()[-1]
                ext = None if TRY_ALL else unsupported_extension(src)
                if ext:
                    return 'SKIP', 'extension: %s' % ext
                cpp = cpp or bool(CPP_PRAGMA.search(src))
                with open(os.path.join(work, f), 'w', encoding='latin-1') as g:
                    g.write((pragma if f.endswith('.hs') else '') + map_imports(src))
            else:
                shutil.copy(p, work)
    # an argument naming one of the program's files (sorting reads its own
    # Main.hs) gets the original, not the copy with its imports rewritten
    args = [os.path.abspath(os.path.join(d, a))
            if a.endswith(('.hs', '.lhs')) and os.path.isfile(os.path.join(d, a)) else a
            for a in args]
    # nofib targets GHC: its Prelude (Applicative, <$>, ...) is the modern one
    # CPP: #include "../x" is relative to the original directory, except
    # the hartel programs' ../Fast2haskell.hs, whose stand-in (GHC's uses
    # its unboxed primitives) is put beside the copy, where it is found first
    flags = ['--cpp', '-I', d] if cpp else []
    if cpp and suite == 'hartel':
        shutil.copy(os.path.join(ROOT, 'tools', 'conformance', 'Fast2haskell.hs'),
                    os.path.join(OUT, suite, 'Fast2haskell.hs'))
    cmd = [YALE, '--haskell98', '--modern-prelude'] + flags + [main] + args
    LAST = (cmd, work, stdin_file, args)
    t0 = time.time()
    try:
        with open(stdin_file or os.devnull, 'rb') as inp:
            r = subprocess.run(cmd, cwd=work, stdin=inp, capture_output=True, timeout=timeout,
                               env=env)
    except subprocess.TimeoutExpired:
        return 'TIMEOUT', '%ds' % timeout
    secs = time.time() - t0
    err = LAST_STDERR = r.stderr.decode('latin-1')
    want = open(expected, 'rb').read()
    if r.returncode != 0:
        first = next((l for l in err.splitlines() if l.strip() and 'STYLE-WARNING' not in l), '')
        kind = 'COMPILE' if re.search(r'^(\S*: )?error: \[[A-Z0-9-]+\]', err, re.M) else 'RUNTIME'
        detail = ' / '.join(l for l in err.splitlines()[:3] if l.strip())
        return kind, detail[:300]
    if r.stdout == want or r.stdout.strip() == want.strip():
        return 'pass', '%.1fs' % secs
    return 'WRONG', 'output differs (%d vs %d bytes)' % (len(r.stdout), len(want))

# nofib checks some programs only by exit status; their expected output is
# then made by GHC (the reference), from the unmodified sources, and cached.
def ghc_expected(d, suite, name, main, args, stdin_file):
    cache = os.path.join(OUT, 'ghc-expected', suite, name)
    out = os.path.join(cache, 'expected.stdout')
    if os.path.exists(out):
        return out
    ghc = shutil.which('ghc')
    if ghc is None:
        return None
    shutil.rmtree(cache, ignore_errors=True)
    shutil.copytree(d, os.path.join(cache, 'src'))
    src = os.path.join(cache, 'src')
    r = subprocess.run([ghc, '-O0', '-o', 'prog', main], cwd=src, capture_output=True)
    if r.returncode != 0:
        return None
    try:
        with open(stdin_file or os.devnull, 'rb') as inp:
            r = subprocess.run([os.path.join(src, 'prog')] + args, cwd=src, stdin=inp,
                               capture_output=True, timeout=300)
    except subprocess.TimeoutExpired:
        return None
    if r.returncode != 0:
        return None
    with open(out, 'wb') as f:
        f.write(r.stdout)
    return out

TRY_ALL = False   # --try-all: run programs SKIP would leave out

def default_programs(suites=('imaginary', 'spectral')):
    progs = []
    for suite in suites:
        for p in sorted(os.listdir(os.path.join(NOFIB, suite))):
            d = os.path.join(NOFIB, suite, p)
            if not os.path.isdir(d):
                continue
            if p == 'hartel':   # a directory of programs
                progs += [os.path.join(d, q) for q in sorted(os.listdir(d))
                          if os.path.isdir(os.path.join(d, q))]
            else:
                progs.append(d)
    return progs

def main():
    argv = sys.argv[1:]
    global TRY_ALL
    timeout, verbose, suites = 120, False, []
    while argv and argv[0].startswith('-'):
        if argv[0] == '-t': timeout = int(argv[1]); argv = argv[2:]
        elif argv[0] == '-v': verbose = True; argv = argv[1:]
        elif argv[0] == '--suite': suites.append(argv[1]); argv = argv[2:]
        elif argv[0] == '--try-all': TRY_ALL = True; argv = argv[1:]
        else: break
    dirs = ([a for a in argv if os.path.isdir(a)]
            or default_programs(tuple(suites) or ('imaginary', 'spectral')))
    os.makedirs(OUT, exist_ok=True)
    counts, lines = {}, []
    for d in dirs:
        rel = os.path.relpath(d.rstrip('/'), NOFIB)
        if rel in KNOWN:
            res, detail = 'KNOWN', KNOWN[rel]
        else:
            res, detail = run_program(d, timeout, verbose)
        counts[res] = counts.get(res, 0) + 1
        line = '%-8s %-28s %s' % (res, os.path.relpath(d, NOFIB), detail)
        lines.append(line)
        print(line, flush=True)
    summary = ', '.join('%d %s' % (n, k) for k, n in sorted(counts.items()))
    print(summary)
    with open(os.path.join(OUT, 'report.txt'), 'w') as f:
        f.write('\n'.join(lines) + '\n' + summary + '\n')

if __name__ == '__main__':
    main()
