#!/usr/bin/env python3
"""Unit tests of metamorphic.py's comparison and pass-finding (no compiler
needed):  python3 tools/conformance/test_metamorphic.py"""
import os
import re
import unittest

import metamorphic as m


def source_list(path, name):
    with open(os.path.join(m.ROOT, path)) as f:
        text = f.read()
    return re.search(r"\(define %s\s+'\(([^)]*)\)" % re.escape(name), text).group(1).split()


class Compare(unittest.TestCase):
    def test_agreement(self):
        self.assertEqual(m.compare(0, b'1\n', 0, b'1\n'), ('ok', ''))

    def test_exit_mismatch(self):
        self.assertEqual(m.compare(0, b'1\n', 1, b'1\n'), ('EXIT', 'exit 1, expected 0'))
        self.assertEqual(m.compare(1, b'', 0, b'')[0], 'EXIT')

    def test_stdout_mismatch(self):
        self.assertEqual(m.compare(0, b'1\n2\n', 0, b'1\n3\n'),
                         ('STDOUT', "line 2: expected '2', got '3'"))

    def test_missing_newline_and_truncation(self):
        self.assertEqual(m.compare(0, b'1\n', 0, b'1')[0], 'STDOUT')
        self.assertIn('<end>', m.compare(0, b'1\n2', 0, b'1')[1])

    def test_no_expected_stdout(self):
        self.assertEqual(m.compare(1, None, 1, b'anything')[0], 'ok')

    def test_timeout(self):
        self.assertEqual(m.compare(0, b'', None, b'')[0], 'TIMEOUT')


class Blame(unittest.TestCase):
    default, noopt = m.CONFIGS[0], m.CONFIGS[1]

    def test_single_pass(self):
        self.assertEqual(m.blame(lambda c: 'inline' in c.flic_off, self.default),
                         'right without inline')
        self.assertEqual(m.blame(lambda c: 'fold' in c.grin_off, self.default),
                         'right without grin fold')

    def test_two_passes(self):
        both = lambda c: 'inline' in c.flic_off and 'ftype' in c.grin_off
        self.assertEqual(m.blame(both, self.default), 'right without inline and grin ftype')

    def test_hidden_by_a_pass(self):
        self.assertEqual(m.blame(lambda c: 'inline' not in c.flic_off, self.noopt),
                         'right with inline on')

    def test_no_pass(self):
        self.assertIn('no pass', m.blame(lambda c: False, self.default))


class Configurations(unittest.TestCase):
    def test_pass_names_match_the_compiler(self):
        self.assertEqual(m.FLIC_PASSES, source_list(
            'src/compiler/backend/optimize.mumble', '*all-optimizers*'))
        self.assertEqual(m.GRIN_PASSES, source_list(
            'src/compiler/grin/grin-opt.mumble', '*all-grin-optimizations*'))

    def test_arguments(self):
        args = {c.name: ' '.join(c.args()) for c in m.CONFIGS + m.SINGLE_PASS_CONFIGS}
        self.assertEqual(args['default'], '')
        self.assertEqual(args['noopt'], '--optimizers none')
        self.assertEqual(args['flic'], '--backend flic')
        self.assertEqual(args['nogrin'], '--grin-optimizations none')
        self.assertEqual(args['no-inline'], '--optimizers -inline')


if __name__ == '__main__':
    unittest.main()
