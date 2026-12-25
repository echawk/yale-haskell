#!/usr/bin/env python3
"""Install the containers package's source in Yale Haskell's library.

    tools/gen/import-containers.py CONTAINERS-DIR

CONTAINERS-DIR is an unpacked containers release from Hackage (0.8.1:
tools/microcabal/mcabal fetch containers puts it in
build/mcabal/packages/containers-0.8.1).  Its modules are copied
into lib/haskell98, each with a unit file marked :package (a
port of a package written against GHC's base, compiled with base's
Prelude in every mode: src/compiler/top/globals.mumble), replacing the
older containers modules there, with two changes: Control.DeepSeq is
imported as ControlDeepSeqBase, which loads faster, and the instances of
YALE_INSTANCES below are added at the end (the release's own, of IsList,
Data and Generic, are under #ifdef __GLASGOW_HASKELL__).
    tools/gen/import-containers.py --instances
adds them to the copies there.  include/containers.h goes to
lib/haskell98/include with one change: Yale Haskell defines
DEFINE_PATTERN_SYNONYMS, as GHC and MicroHs do (Seq's Empty, :<|, :|>).
"""
import os, re, shutil, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIB = os.path.join(ROOT, 'lib', 'haskell98')

# the older containers modules (0.3, nhc98's) that the release replaces
OLD = ['Data/Map.hs', 'Data/Map', 'Data/IntMap.hs', 'Data/IntMap', 'Data/Set.hs',
       'Data/IntSet.hs', 'Data/Sequence.hs', 'Data/Tree.hs', 'Data/Graph.hs']

IMPORTS = '''import qualified GHC.IsList as Yale
import qualified DataDataBase as Yale
'''


def collection(ty, tycon, item, context, data_context, data_cast):
    """The instances of a collection with fromList and toList."""
    name = tycon.split('.')[-1]
    return f'''
instance {context}Yale.IsList {ty} where
  type Item {ty} = {item}
  fromList = fromList
  toList = toList

instance {data_context}Yale.Data {ty} where
  gfoldl f z m = z fromList `f` toList m
  toConstr _ = yaleFromListConstr
  gunfold k z c = case Yale.constrIndex c of
    1 -> k (z fromList)
    _ -> error "gunfold"
  dataTypeOf _ = yaleDataType
{data_cast}
yaleFromListConstr :: Yale.Constr
yaleFromListConstr = Yale.mkConstr yaleDataType "fromList" [] Yale.Prefix

yaleDataType :: Yale.DataType
yaleDataType = Yale.mkDataType "{tycon}" [yaleFromListConstr]
'''


# module file: (LANGUAGE extensions, imports, text to append)
YALE_INSTANCES = {
    'Data/Map/Internal.hs': (['TypeFamilies'], IMPORTS, collection(
        '(Map k a)', 'Data.Map.Internal.Map', '(k, a)', 'Ord k => ',
        '(Yale.Data k, Yale.Data a, Ord k) => ', '  dataCast2 f = Yale.gcast2 f\n')),
    'Data/Set/Internal.hs': (['TypeFamilies'], IMPORTS, collection(
        '(Set a)', 'Data.Set.Internal.Set', 'a', 'Ord a => ',
        '(Yale.Data a, Ord a) => ', '  dataCast1 f = Yale.gcast1 f\n')),
    'Data/IntMap/Internal.hs': (['TypeFamilies'], IMPORTS, collection(
        '(IntMap a)', 'Data.IntMap.Internal.IntMap', '(Int, a)', '',
        'Yale.Data a => ', '  dataCast1 f = Yale.gcast1 f\n')),
    'Data/IntSet/Internal.hs': (['TypeFamilies'], IMPORTS, collection(
        'IntSet', 'Data.IntSet.Internal.IntSet', 'Int', '', '', '')),
    'Data/Sequence/Internal.hs': (['TypeFamilies'],
        'import qualified GHC.IsList as Yale\n', '''
instance Yale.IsList (Seq a) where
  type Item (Seq a) = a
  fromList = fromList
  toList = toList
'''),
    'Data/Tree.hs': (['StandaloneDeriving', 'DeriveDataTypeable', 'DeriveGeneric'],
        'import qualified DataDataBase as Yale\nimport qualified GHC.Generics as Yale\n', '''
deriving instance Yale.Data a => Yale.Data (Tree a)
deriving instance Yale.Generic (Tree a)
deriving instance Yale.Generic1 Tree
'''),
    'Data/Graph.hs': (['StandaloneDeriving', 'DeriveDataTypeable', 'DeriveGeneric'],
        'import qualified DataDataBase as Yale\nimport qualified GHC.Generics as Yale\n', '''
deriving instance Yale.Data vertex => Yale.Data (SCC vertex)
deriving instance Yale.Generic (SCC vertex)
deriving instance Yale.Generic1 SCC
'''),
}
MARK = '\n-- Yale Haskell (tools/gen/import-containers.py):\n'


def add_instances():
    for rel, (exts, imports, text) in YALE_INSTANCES.items():
        path = os.path.join(LIB, rel)
        s = open(path, encoding='utf8').read()
        if MARK in s:
            sys.exit(rel + ': its instances are there already')
        head = re.search(r'^module [\w.]+ ?\($.*?^ *\) where$', s, re.M | re.S)
        if not head:
            sys.exit(rel + ': no module header found')
        s = s[:head.end()] + '\n' + MARK + imports + s[head.end():].rstrip('\n') + '\n' + MARK + text
        s = ''.join('{-# LANGUAGE %s #-}\n' % e for e in exts) + s
        with open(path, 'w', encoding='utf8') as f:
            f.write(s)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    if sys.argv[1] == '--instances':
        return add_instances()
    src_root = sys.argv[1]
    src = os.path.join(src_root, 'src')
    m = re.search(r'^version:\s*(\S+)', open(os.path.join(src_root, 'containers.cabal')).read(), re.M)
    version = m.group(1) if m else '?'
    for old in OLD:
        path = os.path.join(LIB, old)
        if os.path.isdir(path):
            shutil.rmtree(path)
        elif os.path.exists(path):
            os.remove(path)
            hu = path[:-3] + '.hu'
            if os.path.exists(hu):
                os.remove(hu)
    n = 0
    for dirpath, _, files in os.walk(src):
        for f in sorted(files):
            if not f.endswith('.hs'):
                continue
            rel = os.path.relpath(os.path.join(dirpath, f), src)
            dest = os.path.join(LIB, rel)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            text = open(os.path.join(dirpath, f), encoding='utf8').read()
            with open(dest, 'w', encoding='utf8') as out:
                out.write(re.sub(r'(?m)^import Control\.DeepSeq\b',
                                 'import ControlDeepSeqBase', text))
            reldir = os.path.dirname(rel)
            with open(dest[:-3] + '.hu', 'w') as hu:
                hu.write(':output $LIBRARYBIN/%s\n:o= all\n:package\n%s\n'
                         % (reldir + '/' if reldir else '', f))
            n += 1
    add_instances()
    header = open(os.path.join(src_root, 'include', 'containers.h')).read()
    patched = header.replace(
        '#if defined(__GLASGOW_HASKELL__) || defined(__MHS__)\n#define DEFINE_PATTERN_SYNONYMS 1',
        '#if defined(__GLASGOW_HASKELL__) || defined(__MHS__) || defined(__YALE_HASKELL__)\n'
        '#define DEFINE_PATTERN_SYNONYMS 1')
    if patched == header:
        sys.exit('containers.h: the DEFINE_PATTERN_SYNONYMS condition was not found')
    os.makedirs(os.path.join(LIB, 'include'), exist_ok=True)
    with open(os.path.join(LIB, 'include', 'containers.h'), 'w') as f:
        f.write('/* containers %s\'s include/containers.h, with Yale Haskell added to the\n'
                '   DEFINE_PATTERN_SYNONYMS condition (tools/gen/import-containers.py). */\n'
                % version)
        f.write(patched)
    shutil.copyfile(os.path.join(src_root, 'LICENSE'), os.path.join(LIB, 'Data', 'LICENSE.containers'))
    print('containers %s: %d modules into lib/haskell98' % (version, n))


if __name__ == '__main__':
    main()
