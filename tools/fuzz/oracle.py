"""Running the fuzzer's programs: GHC's answers, and Yale Haskell's compared
with them."""
import os
import re
import subprocess

import metamorphic

# not -w: GHC 9.4.7 then fails to find instances such as Eq (Maybe T) in some
# correct programs
GHC = ['ghc', '-O0', '-v0', '-rtsopts']
# GHC2021's Prelude names are in the generated programs
FLAGS = ['--modern-prelude']


def run(cmd, seconds, cwd=None):
    """Exit status (None: timed out), stdout, stderr."""
    try:
        p = subprocess.run(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                           stderr=subprocess.PIPE, timeout=seconds, cwd=cwd)
        return p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired as e:
        return None, e.stdout or b'', e.stderr or b''


def ghc_batch(items, work, seconds):
    """{index: (exit status, stdout)} for ITEMS, (index, text), compiled into
    one executable; a program GHC rejects, or that runs out of time, has a
    string saying so instead."""
    d = os.path.join(work, 'ghc')
    os.makedirs(d, exist_ok=True)
    for i, text in items:
        with open(os.path.join(d, 'P%d.hs' % i), 'w') as f:
            f.write(text.replace('module Main where', 'module P%d (main) where' % i, 1))
    with open(os.path.join(d, 'Driver.hs'), 'w') as f:
        f.write('module Main where\nimport System.Environment\n')
        f.writelines('import qualified P%d\n' % i for i, _ in items)
        f.write('main = do\n  a <- getArgs\n  case a of\n')
        f.writelines('    ["%d"] -> P%d.main\n' % (i, i) for i, _ in items)
    status, out, err = run(GHC + ['Driver.hs', '-o', 'driver'], 200, d)
    if status != 0:
        if len(items) == 1:
            return {items[0][0]: 'compile error: ' + error_line(err or out)}
        # one at a time, to know which
        answers = {}
        for i, text in items:
            answers.update(ghc_batch([(i, text)], os.path.join(work, 'one%d' % i), seconds))
        return answers
    answers = {}
    for i, _ in items:
        status, out, err = run([os.path.join(d, 'driver'), str(i), '+RTS', '-M1g'], seconds)
        if status is None:
            answers[i] = 'no answer in %d s' % seconds
        elif status in (2, 251):
            answers[i] = 'out of stack or heap'
        else:
            answers[i] = (status, out)
    return answers


def error_line(err):
    text = err.decode('utf-8', 'replace')
    lines = [s.strip() for s in text[max(text.find('error:'), 0):].split('\n') if s.strip()]
    return ' '.join(lines[:4])[:300]


def yale(path, config, want, seconds):
    """(result, detail, stdout, stderr) of the program at PATH under CONFIG,
    against WANT, GHC's (exit status, stdout)."""
    env = dict(os.environ, YALE_HASKELL_DIALECT='haskell98')
    env.setdefault('YALE_HASKELL_CACHE', 'library')
    status, out, err = metamorphic.run_yale(FLAGS + config.args() + [path],
                                            subprocess.DEVNULL, seconds, env=env)
    kind, detail = metamorphic.compare(want[0], want[1], status, out)
    if kind == 'EXIT':
        lines = [s.strip() for s in err.decode('utf-8', 'replace').split('\n') if s.strip()]
        lines = [s for s in lines if not re.match(r'(Haskell runtime abort|Warning)', s)]
        detail += ': ' + ' '.join(lines[:3])[:300]
    return kind, detail, out, err
