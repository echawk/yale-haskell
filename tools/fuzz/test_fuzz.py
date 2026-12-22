#!/usr/bin/env python3
"""Unit tests of the fuzzer that need neither GHC nor a build:

    python3 -B tools/fuzz/test_fuzz.py
"""
import hashlib
import os
import subprocess
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(os.path.dirname(HERE), 'conformance')]

import generate          # noqa: E402
import reduce            # noqa: E402

PROGRAMS = range(12)


def digest():
    text = ''.join(generate.generate('test', i).text() for i in PROGRAMS)
    return hashlib.sha256(text.encode()).hexdigest()


class Fuzz(unittest.TestCase):
    def test_same_seed_same_programs(self):
        """Also in other processes, whatever their hash seed."""
        want = digest()
        for seed in ('0', '1', '12345'):
            out = subprocess.run([sys.executable, '-B', os.path.abspath(__file__), '--digest'],
                                 env=dict(os.environ, PYTHONHASHSEED=seed),
                                 stdout=subprocess.PIPE, check=True).stdout
            self.assertEqual(out.decode().strip(), want)

    def test_other_seed_other_programs(self):
        self.assertNotEqual(generate.generate('a', 0).text(), generate.generate('b', 0).text())

    def test_changes_are_undone(self):
        """The reducer's changes shrink the tree and give it back."""
        p = generate.generate('test', 3)
        before = p.text()
        tried = 0
        for change in reduce.changes(p):
            change()()
            tried += 1
            if tried >= 400:
                break
        self.assertGreater(tried, 50)
        self.assertEqual(p.text(), before)


if __name__ == '__main__':
    if sys.argv[1:] == ['--digest']:
        print(digest())
    else:
        unittest.main()
