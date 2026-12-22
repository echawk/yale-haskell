"""Random well-typed Haskell programs that terminate (syntax.py keeps their
numbers and sizes within bounds).  generate(seed, index) gives the same
Program on every machine: all choices come from random.Random(string).random(),
which Python keeps reproducible, and no set or hash order is used.

A program has data types, sometimes classes with instances, functions of
various shapes (list, tree and counted recursion, accumulators, continuations,
higher-order and class-polymorphic functions), and a main that prints calls of
all of them.  Each program first draws which features it favours, so that
different programs exercise different parts of the compiler.
"""
import random

from syntax import (E, P, A, Con, Data, Class, Instance, Program, Bounds, Reject, MAYBE,
                    EITHER, STRING, TOL, either, fn, fun_parts, is_fun, lst, match, maybe,
                    subst, subtypes, tyvars)


class NoExpr(Exception):
    """No expression of the type can be made here (a type variable's value)."""


class Rng:
    def __init__(self, seed):
        self.r = random.Random(seed)

    def below(self, n):
        return int(self.r.random() * n)

    def between(self, a, b):
        return a + self.below(b - a + 1)

    def chance(self, p):
        return self.r.random() < p

    def pick(self, xs):
        return xs[self.below(len(xs))]

    def weighted(self, pairs):
        """An index into PAIRS, whose elements start with their weights."""
        x = self.r.random() * sum(p[0] for p in pairs)
        for i, p in enumerate(pairs):
            x -= p[0]
            if x < 0:
                return i
        return len(pairs) - 1

    def shuffle(self, xs):
        xs = list(xs)
        for i in range(len(xs) - 1, 0, -1):
            j = self.below(i + 1)
            xs[i], xs[j] = xs[j], xs[i]
        return xs


class Fun:
    """A function that can be called: classes maps its type variables to the
    classes they need; fuel is the index of the argument that counts down."""

    def __init__(self, name, ty, classes=None, fuel=None):
        self.name, self.ty, self.classes, self.fuel = name, ty, classes or {}, fuel
        self.args, self.ret = fun_parts(ty)


class Env:
    def __init__(self, vars=(), funs=(), leaves=(), classes=None):
        self.vars = list(vars)            # (name, type), the newest last
        self.funs = list(funs)            # local Funs
        self.leaves = list(leaves)        # (type, thunk, names used): recursive calls
        self.classes = classes or {}      # type variable: classes

    def bind(self, pairs):
        names = [n for n, _ in pairs]
        return Env([v for v in self.vars if v[0] not in names] + list(pairs),
                   [f for f in self.funs if f.name not in names],
                   [x for x in self.leaves if not any(n in names for n in x[2])], self.classes)

    def with_fun(self, f):
        e = self.bind([(f.name, '()')])
        return Env(e.vars[:-1], e.funs + [f], self.leaves, self.classes)

    def with_leaves(self, leaves):
        return Env(self.vars, self.funs, list(leaves) + self.leaves, self.classes)


# features whose weight each program draws
FEATURES = ['case', 'if', 'let', 'call', 'fold', 'lazy', 'section', 'comp', 'point', 'monad',
            'arith', 'string', 'double', 'integer', 'class', 'record', 'where', 'guard',
            'apply', 'listfun', 'hof', 'bits']

BASE = ['Int', 'Int', 'Int', 'Bool', 'Char', 'Integer']

ST_TEXT = '''newtype St a = St { runSt :: Int -> (a, Int) }

instance Functor St where
  fmap f (St g) = St (\\s -> let (a, s1) = g s in (f a, s1))

instance Applicative St where
  pure a = St (\\s -> (a, s))
  St f <*> St g = St (\\s -> let (h, s1) = f s
                                (a, s2) = g s1
                            in (h a, s2))

instance Monad St where
  St g >>= f = St (\\s -> case g s of (a, s1) -> runSt (f a) s1)

getSt :: St Int
getSt = St (\\s -> (s, s))

putSt :: Int -> St ()
putSt n = St (\\_ -> ((), n `rem` 1009))

evalSt :: Int -> St a -> a
evalSt n m = fst (runSt m n)
'''

V2_TEXT = '''data V2 = V2 Int Int
  deriving (Eq, Ord, Show)

instance Num V2 where
  V2 a b + V2 c d = V2 ((a + c) `rem` 1009) ((b + d) `rem` 1009)
  V2 a b * V2 c d = V2 ((a * c - b * d) `rem` 1009) ((a * d + b * c) `rem` 1009)
  negate (V2 a b) = V2 (negate a) (negate b)
  abs (V2 a b) = V2 (abs a) (abs b)
  signum (V2 a b) = V2 (signum a) 0
  fromInteger n = V2 (fromInteger (n `rem` 1009)) 0
'''

MAX_TEXT = '''newtype Top = Top { getTop :: Int }
  deriving (Eq, Ord, Show)

instance Semigroup Top where
  Top a <> Top b = if a >= b then Top a else Top b

instance Monoid Top where
  mempty = Top (-1000)
'''

ST = ('D', 'St', ('v', 'a'))
V2 = ('D', 'V2')
TOP = ('D', 'Top')


class Gen:
    def __init__(self, seed):
        self.rng = Rng(seed)
        self.p = Program()
        self.count = 0
        self.w = {f: self.rng.pick([0.15, 1, 1, 2.5]) for f in FEATURES}
        self.globals = []         # Funs
        self.methods = []         # (class, name, type)
        self.instances = []       # (class, type, class needed of its variables)
        self.budget = 0
        self.imports = []
        self.palette = []         # types the program likes, so that they meet

    # ------------------------------------------------------------ names

    def fresh(self, base, env=None):
        # now and then a name that is already bound: shadowing
        if env and env.vars and self.rng.chance(0.06):
            n = self.rng.pick(env.vars)[0]
            if n[0].islower() and n[-1].isdigit():
                return n
        self.count += 1
        return base + str(self.count)

    def use(self, module):
        if module not in self.imports:
            self.imports.append(module)

    # ------------------------------------------------------------ types

    def has(self, cls, ty, env):
        """Whether TY is an instance of CLS."""
        if ty[0] == 'v':
            cs = env.classes.get(ty[1], ())
            return cls in cs or (cls == 'Eq' and ('Ord' in cs or 'Integral' in cs)) or \
                (cls == 'Ord' and 'Integral' in cs) or \
                any(c.name in cs and c.sup == cls for c in self.p.classes)
        if ty[0] == '->':
            return False
        if cls == 'Integral':
            return ty in ('Int', 'Integer')
        if cls in ('Eq', 'Ord', 'Show'):
            if isinstance(ty, str):
                return True
            if ty[0] == 'D':
                if ty in (V2, TOP):
                    return True
                d = self.table.get(ty[1])
                return d is not None and cls in d.derives + getattr(d, 'custom', []) and \
                    all(self.has(cls, t, env) for t in ty[2:])
            return all(self.has(cls, t, env) for t in ty[1:])
        for c, t, need in self.instances:
            if c == cls:
                s = match(t, ty, {})
                if s is not None and all(self.has(need, s[v], env) for v in tyvars(t)):
                    return True
        return False

    def type(self, d=2, env=None, showable=True):
        """A random type of nesting at most D."""
        r = self.rng
        if d > 0 and self.palette and r.chance(0.65):
            t = r.pick(self.palette)
            if env and env.classes and r.chance(0.5):
                v = r.pick(list(env.classes))
                if not showable or self.has('Show', ('v', v), env):
                    t = r.pick([('v', v), lst(('v', v)), (',', ('v', v), t)])
            return t
        opts = [(8, lambda: r.pick(BASE)), (0.8 * self.w['double'], lambda: 'Double')]
        if env:
            opts += [(4, lambda v=v: ('v', v)) for v in env.classes
                     if not showable or self.has('Show', ('v', v), env)]
        sub = lambda: self.type(d - 1, env, showable)
        if d > 0:
            opts += [(4, lambda: lst(sub())), (1.5, lambda: (',', sub(), sub())),
                     (1.2, lambda: maybe(sub())), (0.5, lambda: either(sub(), sub())),
                     (0.4, lambda: (',', sub(), sub(), sub())), (1, lambda: STRING)]
        for x in self.p.datas:
            if x.vars and d > 0:
                opts.append((2.5, lambda x=x: ('D', x.name) + tuple(sub() for _ in x.vars)))
            elif not x.vars:
                opts.append((3, lambda x=x: x.type))
        if self.has_text('V2'):
            opts.append((1.5, lambda: V2))
        return opts[r.weighted(opts)][1]()

    def has_text(self, name):
        return any(name + ' ' in t for t in self.p.texts)

    # ------------------------------------------------------------ expressions

    def gen(self, ty, env, d):
        self.budget -= 1
        if d <= 0 or self.budget <= 0:
            return self.leaf(ty, env)
        opts = self.options(ty, env, d)
        while opts:
            i = self.rng.weighted(opts)
            try:
                return opts[i][1]()
            except NoExpr:
                del opts[i]
        return self.leaf(ty, env)

    def leaf(self, ty, env):
        r = self.rng
        own = [t for t in env.leaves if t[0] == ty]
        if own and r.chance(0.7):
            return r.pick(own)[1]()
        vs = [v for v in env.vars if v[1] == ty]
        if vs and r.chance(0.8 if ty in BASE else 0.95):
            # the newer, the likelier
            i = max(r.below(len(vs)), r.below(len(vs)))
            return E('var', ty, data=vs[i][0])
        if ty in ('Int', 'Integer', 'Double', 'Bool', 'Char', 'Ordering', '()') or ty == STRING:
            return self.constant(ty)
        if ty[0] == '[]':
            if r.chance(0.5):
                try:
                    return E('list', ty, [self.leaf(ty[1], env) for _ in range(r.between(1, 3))])
                except NoExpr:
                    pass
            return E('list', ty)
        if ty[0] == ',':
            return E('tuple', ty, [self.leaf(t, env) for t in ty[1:]])
        if ty[0] == '->':
            return self.lam(ty, env, 0)
        if ty[0] == 'v':
            fs = [v for v in env.vars if v[1][0] == '->' and fun_parts(v[1])[1] == ty and
                  not any(t == ty for t in fun_parts(v[1])[0])]
            if 'Integral' in env.classes.get(ty[1], ()):
                return E('lit', ty, data=r.between(0, 9))
            if fs:
                f = r.pick(fs)
                args, _ = fun_parts(f[1])
                return E('apply', ty, [E('var', f[1], data=f[0])] +
                         [self.leaf(a, env) for a in args])
            raise NoExpr
        if ty == V2:
            return E('opaque', ty, data=str(r.below(9)))
        if ty == TOP:
            return E('opaque', ty, data='mempty')
        if ty[1] == 'St':
            return E('prim', ty, [self.leaf(ty[2], env)], 'return')
        d = self.table[ty[1]]
        cons = [c for c in d.cons if not any(d.is_self(f) for f in c.fields)]
        c = r.pick(cons)
        return self.con(d, c, ty, [self.leaf(t, env) for t in d.fields_at(c, ty)])

    def constant(self, ty):
        r = self.rng
        if ty in ('Int', 'Integer'):
            k = r.below(20)
            if k < 12:
                n = r.between(0, 10)
            elif k < 17:
                n = r.between(-20, 100)
            else:
                n = r.pick([-1, 1000, -1000, 255, 256, 127, 1001, -7]) if ty == 'Int' or \
                    r.chance(0.5) else r.pick([10 ** 12, -10 ** 18, 2 ** 63, 2 ** 64 + 1,
                                               -2 ** 62, 4611686018427387904, 2 ** 31])
            return E('lit', ty, data=n)
        if ty == 'Double':
            return E('lit', ty, data=r.pick([0.0, 1.0, 0.5, 2.25, -1.5, 10.0, 0.1, 100.0, 3.75]))
        if ty == 'Bool':
            return E('con', ty, data=r.pick(['True', 'False']))
        if ty == 'Ordering':
            return E('con', ty, data=r.pick(['LT', 'EQ', 'GT']))
        if ty == '()':
            return E('con', ty, data='()')
        if ty == 'Char':
            return E('lit', ty, data=r.pick('abcxyzABZ019 _\'"\\\n'))
        return E('lit', ty, data=''.join(r.pick('abcde xyzAB01,"\\') for _ in range(r.below(6))))

    def con(self, d, c, ty, args):
        full = fn(*(d.fields_at(c, ty) + [ty]))
        kind = 'reccon' if c.labels and self.rng.chance(0.4) else 'con'
        e = E(kind, ty, args, c.name)
        e.ty = ty
        del full
        return e

    def lam(self, ty, env, d):
        """A lambda of the function type TY, of one or two parameters."""
        r = self.rng
        args, ret = fun_parts(ty)
        n = len(args) if r.chance(0.9) else 1
        ps = self.params(args[:n], env, lambda t: self.param(t, env))
        env = env.bind([b for p in ps for b in p.binds()])
        return E('lam', ty, [self.gen(fn(*args[n:] + [ret]), env, d - 1)], ps)

    def param(self, ty, env):
        """An irrefutable pattern for a lambda or a definition."""
        r = self.rng
        if ty[0] == ',' and r.chance(0.6):
            p = P('tuple', ty, [self.param(t, env) for t in ty[1:]])
            return self.distinct(P('lazy', ty, [p]) if r.chance(0.2) else p, ty, env)
        if r.chance(0.07):
            return P('wild', ty)
        p = P('var', ty, data=self.fresh('x', env))
        return P('bang', ty, [p]) if r.chance(0.05) else p

    def distinct(self, p, ty, env):
        """P if it binds no name twice, else a variable."""
        names = [n for n, _ in p.binds()]
        return p if len(set(names)) == len(names) else P('var', ty, data=self.fresh('x'))

    def params(self, tys, env, make):
        """One pattern for each type, binding different names."""
        for _ in range(5):
            ps = [make(t) for t in tys]
            names = [n for p in ps for n, _ in p.binds()]
            if len(set(names)) == len(names):
                return ps
        return [P('var', t, data=self.fresh('x')) for t in tys]

    def pattern(self, ty, env, d=2):
        """A pattern that may fail."""
        r = self.rng
        if d <= 0 or r.chance(0.2):
            return P('wild', ty) if r.chance(0.25) else P('var', ty, data=self.fresh('p', env))
        sub = lambda t: self.pattern(t, env, d - 1)
        if r.chance(0.08):
            p = sub(ty)
            if p.kind not in ('var', 'wild'):
                return P('as', ty, [p], self.fresh('w'))
            return p
        if ty in ('Int', 'Integer', 'Char') or (ty == STRING and r.chance(0.3)):
            if r.chance(0.6):
                if ty in ('Int', 'Integer'):
                    return P('lit', ty, data=r.pick([0, 1, 2, 3, 5, 10, -1]))
                return P('lit', ty, data=self.constant(ty).data)
            return P('var', ty, data=self.fresh('n', env))
        if ty == 'Bool':
            return P('con', ty, data=r.pick(['True', 'False']))
        if ty == 'Ordering':
            return P('con', ty, data=r.pick(['LT', 'EQ', 'GT']))
        if ty[0] == ',':
            return P('tuple', ty, [sub(t) for t in ty[1:]])
        if ty[0] == '[]':
            k = r.below(10)
            if k < 2:
                return P('list', ty)
            if k < 4:
                return P('list', ty, [sub(ty[1]) for _ in range(r.between(1, 2))])
            return P('cons', ty, [sub(ty[1]), sub(ty) if r.chance(0.4) else
                                  P('var', ty, data=self.fresh('t', env))])
        if ty[0] == 'D' and ty[1] in self.table:
            x = self.table[ty[1]]
            c = r.pick(x.cons)
            fs = x.fields_at(c, ty)
            if c.labels and r.chance(0.4):
                i = r.below(len(fs))
                return P('rec', ty, [sub(fs[i])], (c.name, [c.labels[i]]))
            return P('con', ty, [sub(t) for t in fs], c.name)
        return P('var', ty, data=self.fresh('p', env))

    def showable(self, env, d=1):
        for _ in range(8):
            t = self.type(d, env)
            if self.has('Show', t, env) and self.reachable(t, env):
                return t
        return 'Int'

    def reachable(self, t, env):
        """Whether a value of T can be made: its type variables have values."""
        for v in tyvars(t):
            if 'Integral' not in env.classes.get(v, ()) and \
                    not any(x[1] == ('v', v) for x in env.vars):
                return False
        return True

    def scrutinee(self, env, d):
        """An expression worth a case, and its type."""
        r = self.rng
        vs = [v for v in env.vars if not is_fun(v[1]) and v[1][0] != 'v' and
              not (v[1][0] == 'D' and v[1][1] not in self.table)]
        if vs and r.chance(0.75):
            n, t = r.pick(vs)
            e = E('var', t, data=n)
            if r.chance(0.35):
                m, u = r.pick(vs)
                return E('tuple', (',', t, u), [e, E('var', u, data=m)])
            return e
        t = self.showable(env, 2)
        return self.gen(t, env, d - 1)

    def rhs(self, ty, env, d, total=True):
        """A right-hand side, perhaps with guards; without TOTAL they may all
        fail, so that the next alternative is tried."""
        r = self.rng
        if d > 0 and r.chance(0.25 * min(self.w['guard'], 2)):
            kids = []
            for _ in range(r.between(1, 2)):
                kids += [self.gen('Bool', env, min(d - 1, 2)), self.gen(ty, env, d - 1)]
            if total or r.chance(0.4):
                kids += [E('var', 'Bool', data='otherwise'), self.gen(ty, env, d - 1)]
            return E('guards', ty, kids)
        return self.gen(ty, env, d)

    def alternatives(self, tys, ty, env, d, kind):
        """Alternatives (or clauses) matching values of TYS, covering all."""
        r = self.rng
        out = []

        def add(ps, total):
            e = env.bind([b for p in ps for b in p.binds()])
            ds, e = self.where(e, d) if kind == 'clause' or r.chance(0.1) else ([], e)
            out.append(E(kind, ty, [self.rhs(ty, e, d, total)] + ds,
                         ps if kind == 'clause' else ps[0]))

        t = tys[0]
        if len(tys) == 1 and t[0] == 'D' and t[1] in self.table and r.chance(0.5):
            # every constructor once
            x = self.table[t[1]]
            for c in r.shuffle(x.cons):
                fs = x.fields_at(c, t)
                ps = self.params(fs, env, lambda u: P('var', u, data=self.fresh('p', env))
                                 if r.chance(0.7) else P('wild', u))
                add([P('con', t, ps, c.name)], True)
            return out
        if len(tys) == 1 and t[0] == '[]' and r.chance(0.4):
            nil = lambda: add([P('list', t)], True)
            cons = lambda: add([P('cons', t, self.params([t[1], t], env, lambda u: P(
                'var', u, data=self.fresh('x', env))))], True)
            for f in r.shuffle([nil, cons]):
                f()
            return out
        for _ in range(r.between(1, 3)):
            add(self.params(tys, env, lambda u: self.pattern(u, env)), False)
        add(self.params(tys, env, lambda u: self.param(u, env) if u[0] != ',' else
                        P('var', u, data=self.fresh('q', env))), True)
        return out

    def where(self, env, d):
        """Local declarations and the environment with them."""
        r = self.rng
        ds = []
        while d > 1 and len(ds) < 3 and r.chance(0.18 * min(self.w['where'], 2)):
            dec, env = self.local(env, d - 1)
            ds.append(dec)
        return ds, env

    def local(self, env, d):
        """A declaration in a let or where.  Its names are new: one that is
        bound outside would change what its neighbours mean."""
        r = self.rng
        if r.chance(0.45):
            f, dec = self.function(env, d, local=True)
            return dec, env.with_fun(f)
        t = self.showable(env, 2)
        if t[0] == ',' and r.chance(0.6):
            ps = self.params(t[1:], env, lambda u: P('var', u, data=self.fresh('v')))
            p, sig = P('tuple', t, ps), False
        else:
            p, sig = P('var', t, data=self.fresh('v')), r.chance(0.5)
        rhs = self.gen(t, env, d)
        return E('val', '()', [rhs], {'pat': p, 'sig': sig}), env.bind(p.binds())

    def mentions(self, e, name):
        return (e.kind == 'var' and e.data == name) or \
            (e.kind == 'call' and e.data[0] == name) or \
            any(self.mentions(k, name) for k in e.kids)

    # ------------------------------------------------------------ calls

    def candidates(self, ty, env):
        """(Fun, substitution, number of arguments) giving a value of TY."""
        out = []
        for f in self.globals + env.funs:
            for n in range(len(f.args), -1, -1):
                if n < len(f.args) and (not is_fun(ty) or (f.fuel is not None and f.fuel >= n)):
                    break
                s = match(fn(*f.args[n:] + [f.ret]), ty, {})
                # a type variable that is not the function's own is a constant
                if s is not None and all(v in f.classes or s[v] == ('v', v) for v in s):
                    out.append((f, s, n))
                    break
        return out

    def call(self, f, s, n, env, d):
        s = dict(s)
        for v in f.classes:
            if v not in s:
                s[v] = self.instantiate(f.classes.get(v, ()), env)
            elif not all(self.has(c, s[v], env) for c in f.classes.get(v, ())):
                raise NoExpr
        args = []
        for i, a in enumerate(f.args[:n]):
            a = subst(a, s)
            args.append(self.fuel(a, env) if i == f.fuel else self.gen(a, env, d - 1))
        return E('call', subst(fn(*f.args[n:] + [f.ret]), s), args, (f.name, None))

    def instantiate(self, classes, env):
        """A type that has CLASSES."""
        for _ in range(12):
            t = 'Int' if 'Integral' in classes and self.rng.chance(0.7) else \
                self.type(1, env, False)
            if self.reachable(t, env) and all(self.has(c, t, env) for c in classes):
                return t
        for t in ('Int', 'Integer', 'Bool'):
            if all(self.has(c, t, env) for c in classes):
                return t
        raise NoExpr

    def fuel(self, ty, env):
        r = self.rng
        n = E('lit', ty, data=r.between(0, 7))
        if r.chance(0.6):
            return n
        return E('op', ty, [self.leaf(ty, env), E('lit', ty, data=r.between(3, 8))], 'mod')

    def options(self, ty, env, d):
        r, w = self.rng, self.w
        g = lambda t, k=1: self.gen(t, env, d - k)
        leaf = lambda t: self.leaf(t, env)
        prim = lambda name, *kids: E('prim', ty, list(kids), name)
        op = lambda o, a, b, t=None: E('op', t or ty, [a, b], o)
        opts = [(3 if any(v[1] == ty for v in env.vars) or
                 any(x[0] == ty for x in env.leaves) else 0.5, lambda: leaf(ty))]
        if is_fun(ty):
            opts += self.function_options(ty, env, d)
        else:
            # any type
            opts += [
                (1.5 * w['if'], lambda: E('if', ty, [g('Bool'), g(ty), g(ty)])),
                (2.5 * w['case'], lambda: self.case(ty, env, d)),
                (1.5 * w['let'], lambda: self.let(ty, env, d)),
                (0.5 * w['apply'], lambda: self.beta(ty, env, d)),
                (1.2 * w['fold'], lambda: self.fold(ty, env, d)),
                (0.8 * w['lazy'], lambda: self.lazy(ty, env, d)),
                (0.6, lambda: self.eliminate(ty, env, d)),
                (0.3 * w['monad'] if self.has_text('newtype St') else 0, lambda: E(
                    'call', ty, [g('Int'), g(('D', 'St', ty))], ('evalSt', None))),
            ]
        for c in self.candidates(ty, env):
            opts.append((2.5 * w['call'], lambda c=c: self.call(*c, env, d)))
        for n, t in env.vars:
            args, ret = fun_parts(t)
            if args and ret == ty:
                opts.append((3, lambda n=n, t=t, args=args: E(
                    'apply', ty, [E('var', t, data=n)] + [g(a) for a in args])))
        for cls, name, t in self.methods:
            args, ret = fun_parts(t)
            s = match(ret, ty, {})
            if s is not None:
                opts.append((1.5 * w['class'], lambda cls=cls, name=name, args=args, s=s:
                             self.method(cls, name, args, s, ty, env, d)))
        for x in self.p.datas:
            for c in x.cons:
                for i, f in enumerate(c.fields):
                    if c.labels and len(x.cons) == 1:
                        s = match(f, ty, {})
                        if s is not None and all(v in s for v in x.vars):
                            opts.append((w['record'], lambda x=x, c=c, i=i, s=s: E(
                                'field', ty, [g(subst(x.type, s))], c.labels[i])))
        extra = {'Int': self.int_options, 'Integer': self.int_options, 'Bool': self.bool_options,
                 'Char': self.char_options, 'Double': self.double_options,
                 'Ordering': self.ordering_options}
        if ty in extra:
            opts += extra[ty](ty, env, d)
        elif ty[0] == 'v':
            if 'Integral' in env.classes.get(ty[1], ()):
                opts += self.int_options(ty, env, d)
        elif ty[0] == '[]':
            opts += self.list_options(ty, env, d)
        elif ty[0] == ',':
            opts += [(6, lambda: E('tuple', ty, [g(t) for t in ty[1:]]))]
            if len(ty) == 3 and ty[1][0] == '[]' and ty[1] == ty[2]:
                e = ty[1][1]
                opts += [(2, lambda: prim(r.pick(['span', 'partition', 'break']),
                                          g(fn(e, 'Bool')), g(ty[1])))]
                self.use('Data.List')
        elif ty == V2:
            opts += [(4, lambda: op(r.pick('+-*'), g(ty), g(ty))),
                     (1, lambda: prim('negate', g(ty)))]
        elif ty == TOP:
            opts += [(3, lambda: op('<>', g(ty), g(ty))),
                     (2, lambda: self.fold_map(ty, env, d))]
        elif ty[0] == 'D':
            opts += self.data_options(ty, env, d)
        return [o for o in opts if o[0] > 0]

    def method(self, cls, name, args, s, ty, env, d):
        s = dict(s)
        if 'a' not in s:
            s['a'] = self.instantiate([cls], env)
        elif not self.has(cls, s['a'], env):
            raise NoExpr
        return E('call', ty, [self.gen(subst(a, s), env, d - 1) for a in args], (name, None))

    def case(self, ty, env, d):
        e = self.scrutinee(env, d)
        return E('case', ty, [e] + self.alternatives([e.ty], ty, env, d - 1, 'alt'))

    def let(self, ty, env, d):
        ds = []
        for _ in range(self.rng.between(1, 2)):
            dec, env = self.local(env, d - 1)
            ds.append(dec)
        return E('let', ty, [self.gen(ty, env, d - 1)] + ds)

    def beta(self, ty, env, d):
        t = self.showable(env, 1)
        f = self.lam(fn(t, ty), env, d)
        o = self.rng.below(3)
        arg = self.gen(t, env, d - 1)
        if o == 0:
            return E('op', ty, [f, arg], self.rng.pick(['$', '$!']))
        return E('apply', ty, [f, arg])

    def fold(self, ty, env, d):
        r = self.rng
        t = self.type(1, env)
        if not self.reachable(t, env):
            t = 'Int'
        g = lambda u: self.gen(u, env, d - 1)
        name = r.pick(['foldr', 'foldr', 'foldl', "foldl'"])
        xs = g(lst(t))
        for x in self.p.datas:
            if x.vars and getattr(x, 'functor', False) and r.chance(0.3):
                xs = g(('D', x.name, t))
        if name == "foldl'":
            self.use('Data.List')
        f = self.gen(fn(t, ty, ty) if name == 'foldr' else fn(ty, t, ty), env, d - 1)
        return E('prim', ty, [f, g(ty), xs], name)

    def fold_map(self, ty, env, d):
        t = self.type(1, env)
        if not self.reachable(t, env):
            t = 'Int'
        return E('prim', ty, [self.gen(fn(t, ty), env, d - 1),
                              self.gen(lst(t), env, d - 1)], 'foldMap')

    def lazy(self, ty, env, d):
        """Values that are not needed, and orders of evaluation that are."""
        r = self.rng
        g = lambda t: self.gen(t, env, d - 1)
        t = self.showable(env, 1)
        bottom = lambda u: E('opaque', u, data=r.pick(['undefined', 'error "no"']))
        k = r.below(6)
        if k == 0:
            return E('prim', ty, [E('tuple', (',', ty, t), [g(ty), bottom(t)])], 'fst')
        if k == 1:
            return E('prim', ty, [E('tuple', (',', t, ty), [bottom(t), g(ty)])], 'snd')
        if k == 2:
            return E('op', ty, [g(t), g(ty)], 'seq')
        if k == 3:
            v = self.fresh('u')
            dec = E('val', '()', [bottom(t)], {'pat': P('var', t, data=v), 'sig': True})
            return E('let', ty, [self.gen(ty, env, d - 1), dec])
        if k == 4:
            return E('apply', ty, [E('lam', fn(t, ty), [g(ty)], [P('wild', t)]), bottom(t)])
        f = self.lam(fn(t, ty), env, d - 1)
        return E('op', ty, [f, g(t)], '$!')

    def eliminate(self, ty, env, d):
        r = self.rng
        g = lambda t: self.gen(t, env, d - 1)
        t, u = self.showable(env, 1), self.showable(env, 1)
        k = r.below(7)
        prim = lambda name, *kids: E('prim', ty, list(kids), name)
        if k == 0:
            return prim('fst', g((',', ty, t)))
        if k == 1:
            return prim('snd', g((',', t, ty)))
        if k == 2:
            return prim('maybe', g(ty), self.gen(fn(t, ty), env, d - 1), g(maybe(t)))
        if k == 3:
            return prim('either', self.gen(fn(t, ty), env, d - 1),
                        self.gen(fn(u, ty), env, d - 1), g(either(t, u)))
        if k == 4:
            self.use('Data.Maybe')
            return prim('fromMaybe', g(ty), g(maybe(ty)))
        if k == 5:
            return prim(r.pick(['head', 'last']), E('op', lst(ty), [g(ty), g(lst(ty))], ':'))
        return prim('uncurry', self.gen(fn(t, u, ty), env, d - 1), g((',', t, u)))

    def function_options(self, ty, env, d):
        r, w = self.rng, self.w
        g = lambda t: self.gen(t, env, d - 1)
        args, ret = fun_parts(ty)
        a, rest = ty[1], ty[2]
        opts = [(6, lambda: self.lam(ty, env, d))]
        if is_fun(rest):
            return opts
        sect = lambda ops, t, side: E('sect', ty, [g(t)], (r.pick(ops), side, t))
        if a == rest and a in ('Int', 'Integer', 'Double'):
            opts += [(3 * w['section'], lambda: sect(['+', '-'], a, 'l')),
                     (2 * w['section'], lambda: sect(['+'], a, 'r')),
                     (w['section'], lambda: E('var', ty, data=r.pick(
                         ['negate', 'abs', 'signum'])))]
        if rest == 'Bool' and not is_fun(a) and self.has('Ord', a, env) and self.reachable(a, env):
            opts += [(3 * w['section'], lambda: sect(['<', '>', '==', '/=', '<=', '>='], a,
                                                     r.pick('lr')))]
            if a in ('Int', 'Integer'):
                opts.append((w['section'], lambda: E('var', ty, data=r.pick(['even', 'odd']))))
        if a == rest and a[0] == '[]':
            opts += [(w['section'], lambda: sect(['++'], a, r.pick('lr'))),
                     (w['section'], lambda: E('var', ty, data='reverse')),
                     (w['section'], lambda: E('sect', ty, [g(a[1])], (':', 'l', a[1])))]
        if rest[0] == 'D' and rest[1] in self.table:
            x = self.table[rest[1]]
            for c in x.cons:
                if x.fields_at(c, rest) == [a]:
                    opts.append((3, lambda c=c: E('con', ty, data=c.name)))
        opts += [(2 * w['point'], lambda: self.compose(ty, env, d)),
                 (0.3, lambda: E('prim', ty, [g(rest)], 'const')),
                 (0.7 * w['listfun'] if a[0] == '[]' and rest[0] == '[]' else 0, lambda: E(
                     'prim', ty, [self.gen(fn(a[1], rest[1]), env, d - 1)], 'map'))]
        return opts

    def compose(self, ty, env, d):
        t = self.showable(env, 1)
        return E('op', ty, [self.gen(fn(t, ty[2]), env, d - 1),
                            self.gen(fn(ty[1], t), env, d - 1)], '.')

    def int_options(self, ty, env, d):
        r, w = self.rng, self.w
        g = lambda t: self.gen(t, env, d - 1)
        prim = lambda name, *kids: E('prim', ty, list(kids), name)
        op = lambda o, a, b: E('op', ty, [a, b], o)

        def divide():
            o = r.pick(['div', 'mod', 'quot', 'rem'])
            if r.chance(0.7):
                k = E('lit', ty, data=r.pick([1, 2, 3, 5, 7, 10, 16, -1, -2, -3, -10]))
            else:
                k = E('op', ty, [E('prim', ty, [g(ty)], 'abs'), E('lit', ty, data=1)], '+')
            return op(o, g(ty), k)

        def list_type():
            t = self.type(1, env)
            return lst(t if self.reachable(t, env) else 'Int')
        opts = [(4 * w['arith'], lambda: op('+', g(ty), g(ty))),
                (3 * w['arith'], lambda: op('-', g(ty), g(ty))),
                (2 * w['arith'], lambda: op('*', g(ty), g(ty))),
                (1.5 * w['arith'], divide),
                (0.7, lambda: prim(r.pick(['abs', 'negate', 'signum']), g(ty))),
                (0.4, lambda: E('neg', ty, [g(ty)])),
                (0.8, lambda: prim(r.pick(['max', 'min', 'gcd', 'subtract'][:3 if ty != 'Int'
                                                                           else 4]),
                                   g(ty), g(ty))),
                (w['listfun'], lambda: prim('sum', g(lst(ty)))),
                (1.0 * w['listfun'] if ty == 'Int' else 0, lambda: prim(
                    'length', g(list_type())))]
        if ty == 'Int':
            opts += [(0.7 * w['integer'], lambda: prim('fromIntegral', g('Integer'))),
                     (0.4 * w['string'], lambda: prim('ord', g('Char')))]
            opts += [(0.6 * w['double'], lambda: prim(r.pick(['truncate', 'round', 'floor',
                                                             'ceiling']), g('Double')))]
            for x in self.p.datas:
                if 'Enum' in x.derives:
                    opts.append((1, lambda x=x: prim('fromEnum', g(x.type))))
            opts += [(0.7 * w['bits'], lambda: self.bits(ty, env, d)),
                     (0.5 if self.has_text('Top') else 0,
                      lambda: E('field', ty, [g(TOP)], 'getTop')),
                     (0.4, lambda: prim('fromEnum', g(r.pick(['Bool', 'Char', 'Ordering']))))]
            self.use('Data.Char')
        elif ty == 'Integer':
            opts += [(w['arith'], lambda: prim('product', g(lst(ty)))),
                     (0.8, lambda: prim('toInteger', g('Int')))]
        return opts

    def bits(self, ty, env, d):
        r = self.rng
        self.use('Data.Bits')
        a = self.gen(ty, env, d - 1)
        if r.chance(0.3):
            return E('prim', ty, [a, E('lit', ty, data=r.between(0, 5))], 'shiftR')
        return E('op', ty, [a, self.gen(ty, env, d - 1)], r.pick(['.&.', '.|.', 'xor']))

    def bool_options(self, ty, env, d):
        r, w = self.rng, self.w
        g = lambda t: self.gen(t, env, d - 1)
        prim = lambda name, *kids: E('prim', ty, list(kids), name)

        def compare():
            t = self.type(1, env)
            o = r.pick(['==', '/=', '<', '<=', '>', '>='])
            if not self.reachable(t, env) or not self.has(
                    'Eq' if o in ('==', '/=') else 'Ord', t, env):
                t = 'Int'
            return E('op', ty, [g(t), g(t)], o)

        def quantify():
            t = self.showable(env, 1)
            return prim(r.pick(['all', 'any']), self.gen(fn(t, ty), env, d - 1), g(lst(t)))

        def member():
            t = self.type(1, env)
            if not self.reachable(t, env) or not self.has('Eq', t, env):
                t = 'Int'
            return E('op', ty, [g(t), g(lst(t))], 'elem')
        return [(5, compare), (2, lambda: E('op', ty, [g(ty), g(ty)], r.pick(['&&', '||']))),
                (1, lambda: prim('not', g(ty))), (0.7 * w['listfun'], quantify),
                (0.7 * w['listfun'], member),
                (0.7, lambda: prim(r.pick(['even', 'odd']), g(r.pick(['Int', 'Int', 'Integer'])))),
                (0.6, lambda: prim('null', g(lst(self.showable(env, 1))))),
                (0.4 * w['string'], lambda: prim(r.pick(['isDigit', 'isAlpha', 'isUpper']),
                                                 g('Char')))]

    def ordering_options(self, ty, env, d):
        def compare():
            t = self.showable(env, 1)
            if not self.has('Ord', t, env):
                t = 'Int'
            return E('prim', ty, [self.gen(t, env, d - 1), self.gen(t, env, d - 1)], 'compare')
        return [(8, compare)]

    def char_options(self, ty, env, d):
        g = lambda t: self.gen(t, env, d - 1)
        self.use('Data.Char')

        def from_int():
            k = E('op', 'Int', [g('Int'), E('lit', 'Int', data=26)], 'mod')
            return E('prim', ty, [E('op', 'Int', [E('lit', 'Int', data=self.rng.pick([65, 97])),
                                                  k], '+')], 'chr')
        return [(1.5, lambda: E('prim', ty, [g(ty)], self.rng.pick(['toUpper', 'toLower']))),
                (1.5, from_int), (3, lambda: self.constant(ty))]

    def double_options(self, ty, env, d):
        r = self.rng
        g = lambda t: self.gen(t, env, d - 1)
        op = lambda o, a, b: E('op', ty, [a, b], o)
        return [(6, lambda: op(r.pick('+-*'), g(ty), g(ty))),
                (1.5, lambda: op('/', g(ty), E('lit', ty, data=r.pick([2.0, 4.0, -8.0, 3.0])))),
                (2, lambda: E('prim', ty, [g(r.pick(['Int', 'Int', 'Integer']))],
                              'fromIntegral')),
                (1, lambda: E('prim', ty, [g(ty)], r.pick(['abs', 'negate']))),
                (0.7, lambda: E('prim', ty, [g(ty), g(ty)], r.pick(['max', 'min']))),
                (2, lambda: self.constant(ty))]

    def list_options(self, ty, env, d):
        r, w = self.rng, self.w
        t = ty[1]
        g = lambda u: self.gen(u, env, d - 1)
        prim = lambda name, *kids: E('prim', ty, list(kids), name)
        lf = w['listfun']
        small = lambda: E('lit', 'Int', data=r.between(0, 6))

        def some():
            u = self.type(1, env)
            return u if self.reachable(u, env) else 'Int'

        def mapping():
            u = some()
            return prim(r.pick(['map', 'map', 'concatMap']) if t[0] != '->' else 'map',
                        None, g(lst(u))), u

        def do_map():
            e, u = mapping()
            e.kids[0] = self.gen(fn(u, t if e.data == 'map' else ty), env, d - 1)
            return e

        def zip_with():
            u, v = some(), some()
            return prim('zipWith', self.gen(fn(u, v, t), env, d - 1), g(lst(u)), g(lst(v)))

        def map_maybe():
            u = some()
            self.use('Data.Maybe')
            return prim('mapMaybe', self.gen(fn(u, maybe(t)), env, d - 1), g(lst(u)))

        def scan():
            u = some()
            f = r.pick(['scanl', 'scanr'])
            return prim(f, self.gen(fn(t, u, t) if f == 'scanl' else fn(u, t, t), env, d - 1),
                        g(t), g(lst(u)))

        def iterate():
            return prim('take', small(), E('prim', ty, [self.gen(fn(t, t), env, d - 1), g(t)],
                                           'iterate'))

        def cycle():
            # an infinite list, cut at once
            return prim('take', small(), E('prim', ty, [E('op', ty, [g(t), g(ty)], ':')],
                                           'cycle'))
        opts = [(3, lambda: E('op', ty, [g(t), g(ty)], ':')),
                (2, lambda: E('list', ty, [g(t) for _ in range(r.between(1, 4))])),
                (2, lambda: E('op', ty, [g(ty), g(ty)], '++')),
                (4 * lf, do_map), (2 * lf, lambda: prim('filter', g(fn(t, 'Bool')), g(ty))),
                (0.8 * lf, lambda: prim('reverse', g(ty))),
                (0.8 * lf, lambda: prim(r.pick(['take', 'drop']), g('Int') if r.chance(0.3)
                                        else small(), g(ty))),
                (0.6 * lf, lambda: prim(r.pick(['takeWhile', 'dropWhile']), g(fn(t, 'Bool')),
                                        g(ty))),
                (lf, zip_with), (0.5 * lf, map_maybe), (0.6 * lf, scan),
                (0.5 * lf, iterate), (0.3 * lf, cycle),
                (0.3 * lf, lambda: prim('concat', g(lst(ty)))),
                (0.4, lambda: prim('replicate', small(), g(t))),
                (2 * w['comp'], lambda: self.comprehension(ty, env, d))]
        if self.has('Ord', t, env):
            self.use('Data.List')
            opts += [(0.6 * lf, lambda: prim('sort', g(ty))),
                     (0.4 * lf, lambda: prim('nub', g(ty)))]
        if t in ('Int', 'Integer'):
            opts += [(3, lambda: E('range', ty, [self.leaf(t, env)], r.between(0, 9)))]
        if t == 'Char':
            def shown():
                u = self.type(2, env)
                if not self.reachable(u, env) or not self.has('Show', u, env):
                    u = 'Int'
                return prim('show', g(u))
            opts += [(5 * w['string'], shown), (w['string'], lambda: self.constant(STRING)),
                     (0.4 * w['string'], lambda: prim('unwords', g(lst(STRING))))]
        if t[0] == ',' and len(t) == 3:
            opts.append((3 * lf, lambda: prim('zip', g(lst(t[1])), g(lst(t[2])))))
        for x in self.p.datas:
            if 'Enum' in x.derives and t == x.type and 'Bounded' in x.derives:
                opts.append((3, lambda: E('opaque', ty, data='[minBound .. maxBound]')))
        opts.append((0.5 * w['monad'], lambda: self.do(ty, env, d)))
        return opts

    def comprehension(self, ty, env, d):
        r = self.rng
        stmts, kids = [], []
        for i in range(r.between(1, 3)):
            k = 0 if i == 0 else r.below(4)
            if k == 0:
                t = self.showable(env, 1)
                p = self.pattern(t, env, 1) if r.chance(0.3) else \
                    P('var', t, data=self.fresh('g', env))
                kids.append(self.gen(lst(t), env, d - 2))
                stmts.append(('gen', p))
                env = env.bind(p.binds())
            elif k < 3:
                kids.append(self.gen('Bool', env, d - 2))
                stmts.append(('guard',))
            else:
                t = self.showable(env, 1)
                kids.append(self.gen(t, env, d - 2))
                stmts.append(('let', self.fresh('h')))
                env = env.bind([(stmts[-1][1], t)])
        return E('comp', ty, kids + [self.gen(ty[1], env, d - 1)], tuple(stmts))

    def do(self, ty, env, d):
        """A do block of a monad type: [], Maybe or St."""
        r = self.rng
        at = (lambda t: lst(t)) if ty[0] == '[]' else (lambda t: ty[:2] + (t,))
        result = ty[1] if ty[0] == '[]' else ty[2]
        stmts, kids = [], []
        state = ty[1] == 'St'
        for _ in range(r.between(1, 3)):
            k = r.below(6)
            if state and k == 0:
                kids.append(E('call', at('()'), [self.gen('Int', env, d - 2)], ('putSt', None)))
                stmts.append(('do',))
            elif k == 1:
                t = self.showable(env, 1)
                kids.append(self.gen(t, env, d - 2))
                stmts.append(('let', self.fresh('h')))
                env = env.bind([(stmts[-1][1], t)])
            else:
                t = 'Int' if state and r.chance(0.6) else self.showable(env, 1)
                p = self.pattern(t, env, 1) if not state and r.chance(0.3) else \
                    P('var', t, data=self.fresh('m', env))
                kids.append(self.gen(at(t), env, d - 2))
                stmts.append(('bind', p))
                env = env.bind(p.binds())
        last = E('prim', ty, [self.gen(result, env, d - 1)], 'return') if r.chance(0.7) else \
            self.gen(ty, env, d - 1)
        return E('do', ty, kids + [last], tuple(stmts))

    def data_options(self, ty, env, d):
        r, w = self.rng, self.w
        g = lambda t: self.gen(t, env, d - 1)
        opts = []
        if ty[1] == 'St':
            a = ty[2]
            t = self.showable(env, 1)
            return [(3, lambda: self.do(ty, env, d)),
                    (1, lambda: E('prim', ty, [g(fn(t, a)), g(ty[:2] + (t,))], 'fmap')),
                    (1, lambda: E('op', ty, [g(ty[:2] + (t,)), g(fn(t, ty))], '>>=')),
                    (3 if a == 'Int' else 0, lambda: E('call', ty, [], ('getSt', None))),
                    (1.5 if a[0] == '[]' else 0, lambda: E(
                        'prim', ty, [g(fn(t, ty[:2] + (a[1],))), g(lst(t))], 'mapM'))]
        x = self.table[ty[1]]
        for c in x.cons:
            fs = x.fields_at(c, ty)
            opts.append((4 if fs else 1, lambda c=c, fs=fs: self.con(x, c, ty, [g(t) for t in fs])))
            if c.labels and len(x.cons) == 1:
                def update(c=c, fs=fs):
                    ix = sorted(r.shuffle(range(len(fs)))[:r.between(1, 2)])
                    if x.vars:
                        ix = ix[:1]
                        # an update may not leave a type variable open
                    return E('recupd', ty, [g(ty)] + [g(fs[i]) for i in ix],
                             tuple(c.labels[i] for i in ix))
                opts.append((1.5 * w['record'], update))
        if ty[1] == 'Maybe':
            t = self.showable(env, 1)
            opts += [(1.5 * w['monad'], lambda: self.do(ty, env, d)),
                     (0.8, lambda: E('prim', ty, [g(fn(t, ty[2])), g(maybe(t))], 'fmap')),
                     (0.8 * w['listfun'], lambda: E('prim', ty, [g(fn(ty[2], 'Bool')),
                                                                 g(lst(ty[2]))], 'find')),
                     (0.6 * w['monad'], lambda: E('op', ty, [g(maybe(t)), g(fn(t, ty))], '>>='))]
            self.use('Data.List')
            if self.has('Eq', t, env):
                opts.append((0.7, lambda: E('prim', ty, [g(t), g(lst((',', t, ty[2])))],
                                            'lookup')))
        elif getattr(x, 'functor', False):
            t = self.showable(env, 1)
            opts.append((2, lambda: E('prim', ty, [g(fn(t, ty[2])), g(ty[:2] + (t,))], 'fmap')))
        return opts

    # ------------------------------------------------------------ functions

    def function(self, env, d, local=False, name=None):
        """A function definition: its Fun and its declaration."""
        r = self.rng
        classes = {}
        if not local and r.chance(0.35):
            for v in ['a', 'b'][:r.between(1, 2)]:
                cs = []
                if r.chance(0.35):
                    cs.append('Integral')
                elif r.chance(0.6):
                    cs.append(r.pick(['Eq', 'Ord']))
                if r.chance(0.7):
                    cs.append('Show')
                if self.p.classes and r.chance(0.5):
                    cs.append(r.pick(self.p.classes).name)
                classes[v] = cs
        name = name or self.fresh('go' if local else 'f')
        outer = env
        fenv = Env(env.vars, env.funs, [], dict(env.classes, **classes))
        shape = r.weighted([(3.5, 'plain'), (4, 'list'), (1.2, 'fuel'), (0.4, 'fuel2'),
                            (2 if any(x.recursive for x in self.p.datas) else 0, 'tree'),
                            (0.8, 'cont'), (0.5, 'point')])
        shape = ['plain', 'list', 'fuel', 'fuel2', 'tree', 'cont', 'point'][shape]
        extra = [self.type(1, fenv, False) for _ in range(r.weighted([(3, 0), (4, 1), (2, 2)]))]
        # each variable of its own gets an argument, or the result could
        # not be made
        for v in classes:
            if not any(('v', v) in subtypes(t) and t[0] in ('v', ',') for t in extra):
                extra.append(('v', v))
        if r.chance(0.3 * min(self.w['hof'], 2)):
            t = self.type(0, fenv, False)
            u = self.type(0, fenv, False)
            extra.append(fn(t, u) if r.chance(0.7) else fn(t, u, u))
        ret = 'Int' if r.chance(0.25) else self.type(2, fenv)
        for _ in range(4):
            if self.has('Show', ret, fenv):
                break
            ret = self.type(1, fenv)
        else:
            ret = 'Int'
        acc = None
        sig = not local or bool(classes) or r.chance(0.6)
        data = {'name': name, 'shape': shape, 'sig': sig, 'tyvars': list(classes)}
        mk = getattr(self, 's_' + shape)
        ty, clauses, fuel, acc = mk(name, fenv, extra, ret, d)
        data['acc'] = acc
        data['shape'] = {'cont': 'list', 'point': 'plain'}.get(shape, shape)
        data['constraints'] = [c + ' ' + v for v in classes for c in classes[v]]
        dec = E('fun', ty, clauses, data)
        # a variable without a class is still the function's own
        f = Fun(name, ty, classes, fuel)
        del outer
        return f, dec

    def clause(self, ps, ret, env, d, total=True):
        env = env.bind([b for p in ps for b in p.binds()])
        ds, env = self.where(env, d)
        return E('clause', ret, [self.rhs(ret, env, d, total)] + ds, ps)

    def s_plain(self, name, env, extra, ret, d):
        r = self.rng
        tys = extra or [self.type(2, env)]
        ty = fn(*tys + [ret])
        plain = [not is_fun(t) and t[0] != 'v' for t in tys]
        if any(plain) and r.chance(0.55):
            out = []
            for _ in range(r.between(1, 3)):
                ps = self.params(list(range(len(tys))), env, lambda i: self.pattern(
                    tys[i], env) if plain[i] and r.chance(0.7) else
                    P('var', tys[i], data=self.fresh('a', env)))
                out.append(self.clause(ps, ret, env, d, False))
            out.append(self.clause(self.params(tys, env, lambda t: P(
                'var', t, data=self.fresh('a', env))), ret, env, d))
            return ty, out, None, None
        ps = self.params(tys, env, lambda t: self.param(t, env))
        return ty, [self.clause(ps, ret, env, d)], None, None

    def s_point(self, name, env, extra, ret, d):
        """A definition without parameters: a composition."""
        a = self.type(1, env)
        if tyvars(a) or tyvars(ret) or env.classes:
            return self.s_plain(name, env, extra, ret, d)
        ty = fn(a, ret)
        return ty, [E('clause', ty, [self.compose(ty, env, d)], [])], None, None

    def recursion(self, env, name, extra, ret, first, acc, rec, kid, child):
        """A leaf for the environment: the recursive call on CHILD(), made
        from the variable KID, with the other arguments the same, or new for an accumulator."""
        names = [name, kid] + [n for n, _ in extra]

        def call():
            args = []
            for i, (n, t) in enumerate(extra):
                if i == acc or (self.rng.chance(0.08) and not is_fun(t)):
                    args.append(self.gen(t, env, 2))
                else:
                    args.append(E('var', t, data=n))
            args.insert(first, child())
            return E('call', ret, args, (name, rec))
        return ret, call, names

    def s_list(self, name, env, extra, ret, d):
        """Recursion on a list, perhaps with an accumulator."""
        r = self.rng
        t = self.type(1, env)
        if not self.reachable(t, env.bind([('_', u) for u in extra])):
            t = 'Int'
        acc = None
        if r.chance(0.45):
            extra = [ret] + extra
            acc = 0
        first = r.pick([0, len(extra)])
        tys = list(extra)
        tys.insert(first, lst(t))
        names = [(self.fresh('a'), u) for u in extra]
        ps = [P('bang', u, [P('var', u, data=n)]) if i == acc and r.chance(0.2) else
              P('var', u, data=n) for i, (n, u) in enumerate(names)]
        ty = fn(*tys + [ret])

        def clause(p, leaves_of):
            qs = list(ps)
            qs.insert(first, p)
            e = env.bind([b for q in qs for b in q.binds()])
            leaves = [self.recursion(e, name, names, ret, first, acc, 0, n,
                                     lambda n=n: E('var', lst(t), data=n))
                      for n in leaves_of]
            e = e.with_leaves(leaves)
            if leaves and acc is not None and r.chance(0.7):
                rhs = leaves[0][1]()
                if r.chance(0.4):
                    rhs = E('if', ret, [self.gen('Bool', e, 2), rhs, leaves[0][1]()])
                return E('clause', ret, [rhs], qs)
            if leaves:
                # use the recursive call for sure, in most functions
                for _ in range(4):
                    c = self.clause(qs, ret, e, d)
                    if any(self.mentions(k, name) for k in c.kids):
                        return c
            return self.clause(qs, ret, e, d)
        x, rest = self.fresh('x'), self.fresh('t')
        elem = P('var', t, data=x)
        if r.chance(0.25):
            elem = self.param(t, env)
        out = [clause(P('list', lst(t)), [])]
        if r.chance(0.2):
            x1, x2, t2 = self.fresh('x'), self.fresh('x'), self.fresh('t')
            out.append(clause(P('cons', lst(t), [P('var', t, data=x1), P('cons', lst(t), [
                P('var', t, data=x2), P('var', lst(t), data=t2)])]), [t2]))
        out.append(clause(P('cons', lst(t), [elem, P('var', lst(t), data=rest)]), [rest]))
        if len(out) == 2 and r.chance(0.2):
            out.reverse()
        return ty, out, None, acc is not None

    def s_cont(self, name, env, extra, ret, d):
        """Recursion on a list with a continuation."""
        t = self.type(1, env)
        if not self.reachable(t, env.bind([('_', u) for u in extra])):
            t = 'Int'
        k, x, rest, v = self.fresh('k'), self.fresh('x'), self.fresh('t'), self.fresh('r')
        names = [(self.fresh('a'), u) for u in extra]
        kt = fn(ret, ret)
        ty = fn(*[lst(t)] + extra + [kt, ret])
        ps = [P('var', u, data=n) for n, u in names] + [P('var', kt, data=k)]
        e = env.bind(names)
        base = E('clause', ret, [E('apply', ret, [E('var', kt, data=k), self.gen(ret, e, d)])],
                 [P('list', lst(t))] + ps)
        e2 = e.bind([(x, t), (rest, lst(t)), (v, ret)])
        body = E('lam', kt, [E('apply', ret, [E('var', kt, data=k), self.gen(ret, e2, d)])],
                 [P('var', ret, data=v)])
        step = E('clause', ret, [E('call', ret, [E('var', lst(t), data=rest)] + [
            E('var', u, data=n) for n, u in names] + [body], (name, 0))],
            [P('cons', lst(t), [P('var', t, data=x), P('var', lst(t), data=rest)])] + ps)
        return ty, [base, step], None, None

    def counted(self, name, env, extra, ret, d, steps):
        """Recursion on a counter that goes down by one of STEPS."""
        r = self.rng
        acc = None
        if len(steps) == 1 and r.chance(0.5):
            extra, acc = [ret] + extra, 0
        n = self.fresh('n')
        names = [(self.fresh('a'), u) for u in extra]
        first = r.pick([0, len(extra)])
        tys = list(extra)
        tys.insert(first, 'Int')
        ps = [P('var', u, data=m) for m, u in names]
        ps.insert(first, P('var', 'Int', data=n))
        e = env.bind([b for q in ps for b in q.binds()])
        var = E('var', 'Int', data=n)
        lit = lambda k: E('lit', 'Int', data=k)
        leaves = [self.recursion(e, name, names, ret, first, acc, i, n, lambda k=k: E(
            'op', 'Int', [var.copy(), lit(k)], '-')) for i, k in enumerate(steps)]
        base = self.gen(ret, e, d - 1)
        e2 = e.with_leaves(leaves)
        for _ in range(4):
            step = leaves[0][1]() if acc is not None else self.gen(ret, e2, d)
            if self.mentions(step, name):
                break
        cond = E('op', 'Bool', [var, lit(0 if len(steps) == 1 else 1)], '<=')
        if r.chance(0.5):
            rhs = E('guards', ret, [cond, base, E('var', 'Bool', data='otherwise'), step])
        else:
            rhs = E('if', ret, [cond, base, step])
        return fn(*tys + [ret]), [E('clause', ret, [rhs], ps)], first, acc is not None

    def s_fuel(self, name, env, extra, ret, d):
        return self.counted(name, env, extra, ret, d, [1])

    def s_fuel2(self, name, env, extra, ret, d):
        return self.counted(name, env, extra, ret, d, [1, 2])

    def s_tree(self, name, env, extra, ret, d):
        """Recursion on a recursive data type."""
        r = self.rng
        x = r.pick([x for x in self.p.datas if x.recursive])
        t = x.type
        if x.vars:
            u = r.pick(BASE)
            t = ('D', x.name) + tuple(u for _ in x.vars)
        names = [(self.fresh('a'), u) for u in extra]
        first = r.pick([0, len(extra)])
        tys = list(extra)
        tys.insert(first, t)
        out = []
        for c in r.shuffle(x.cons):
            fs = x.fields_at(c, t)
            qs = [P('var', u, data=self.fresh('l' if u == t else 'x')) for u in fs]
            ps = [P('var', u, data=n) for n, u in names]
            ps.insert(first, P('con', t, qs, c.name))
            e = env.bind([b for q in ps for b in q.binds()])
            children = [q.data for q in qs if q.ty == t]
            leaves = [self.recursion(e, name, names, ret, first, None, i, n,
                                     lambda n=n: E('var', t, data=n))
                      for i, n in enumerate(children)]
            e = e.with_leaves(leaves)
            for _ in range(4):
                cl = self.clause(ps, ret, e, d)
                if not children or any(self.mentions(k, name) for k in cl.kids):
                    break
            out.append(cl)
        return fn(*tys + [ret]), out, None, None

    # ------------------------------------------------------------ data and classes

    def datatype(self):
        r = self.rng
        name = self.fresh('T')
        kind = r.weighted([(2, 0), (2, 0), (3, 0), (2.5, 0), (1, 0), (1.2, 0)])
        self.count += 1
        cname = lambda i: 'ABCDEF'[i] + name[1:]
        derives = ['Eq', 'Ord', 'Show']
        vars = []
        field = lambda: self.type(1)
        strict = lambda fs: tuple(i for i in range(len(fs)) if r.chance(0.15))
        if kind == 0:           # an enumeration
            cons = [Con(cname(i), []) for i in range(r.between(2, 5))]
            derives += ['Enum', 'Bounded']
        elif kind == 1:         # a record
            vars = ['a'] if r.chance(0.3) else []
            fs = [field() for _ in range(r.between(1, 4))] + ([('v', 'a')] if vars else [])
            cons = [Con(cname(0), fs, ['g%s%d' % (name[1:], i) for i in range(len(fs))],
                        strict(fs))]
        elif kind == 2:         # a sum
            vars = ['a'] if r.chance(0.35) else []
            cons = []
            for i in range(r.between(2, 4)):
                fs = [field() for _ in range(r.below(4))]
                if vars and (i == 0 or r.chance(0.3)):
                    fs.append(('v', 'a'))
                cons.append(Con(cname(i), fs, None, strict(fs)))
        elif kind == 3:         # a recursive type
            vars = ['a'] if r.chance(0.6) else []
            self_t = ('D', name) + tuple(('v', v) for v in vars)
            e = ('v', 'a') if vars else field()
            k = r.below(4)
            if k == 0:
                cons = [Con(cname(0), []), Con(cname(1), [self_t, e, self_t], None,
                                               (0, 2) if r.chance(0.2) else ())]
            elif k == 1:
                cons = [Con(cname(0), [e]), Con(cname(1), [self_t, self_t])]
            elif k == 2:
                cons = [Con(cname(0), []), Con(':%', [e, self_t], infix='infixr 5 :%')]
            else:
                cons = [Con(cname(0), [e]), Con(cname(1), [self_t, self_t]),
                        Con(cname(2), ['Int', self_t]), Con(cname(3), [self_t])]
        elif kind == 4:         # an infix constructor
            f, g = field(), field()
            cons = [Con(':*', [f, g], infix=r.pick(['infixl 6 :*', 'infixr 3 :*', 'infix 4 :*']))]
        else:
            cons = [Con(cname(0), [field()], ['un' + name] if r.chance(0.5) else None)]
        if any(c.infix and c.infix.split()[-1] == k.name for c in cons
               for d in self.p.datas for k in d.cons):
            return
        d = Data(name, vars, cons, derives, newtype=kind == 5)
        d.custom = []
        if kind == 0 and r.chance(0.3):
            # an order of its own
            d.derives = ['Eq', 'Show', 'Enum', 'Bounded']
            d.custom = ['Ord']
            self.p.texts.append('instance Ord %s where\n  %s\n' % (name, r.pick([
                'compare x y = compare (fromEnum y) (fromEnum x)',
                'x <= y = fromEnum x * 2 `mod` 5 <= fromEnum y * 2 `mod` 5'])))
        elif not vars and kind in (0, 5) and r.chance(0.2):
            d.derives.remove('Show')
            d.custom = ['Show']
            if kind == 0:
                body = 'show x = "<" ++ replicate (fromEnum x) \'*\' ++ ">"'
            else:
                body = 'showsPrec n (%s x) = showParen (n > 5) (showString "wrap " . ' \
                    'showsPrec 6 x)' % cons[0].name
            self.p.texts.append('instance Show %s where\n  %s\n' % (name, body))
        self.p.datas.append(d)
        self.table = self.p.table()
        if vars == ['a'] and all(f == ('v', 'a') or d.is_self(f) or not tyvars(f)
                                 for c in cons for f in c.fields) and r.chance(0.7):
            d.functor = True
            self.p.texts.append(functor_text(d))

    def classes(self):
        """One or two classes, the second perhaps a subclass, and instances."""
        r = self.rng
        for n in range(r.between(1, 2)):
            name = self.fresh('C')
            sup = None
            if self.p.classes and r.chance(0.6):
                sup = self.p.classes[0].name
            elif r.chance(0.3):
                sup = r.pick(['Show', 'Eq'])
            a = ('v', 'a')
            shapes = [lambda: fn(a, self.type(1)), lambda: fn(a, 'Int'), lambda: fn(a, a, a),
                      lambda: fn('Int', a, a), lambda: fn(a, a, 'Bool'), lambda: a,
                      lambda: fn(a, STRING), lambda: fn(self.type(0), a)]
            methods = []
            env = Env(classes={'a': [name]})
            c = Class(name, sup, methods)
            self.p.classes.append(c)
            for i in range(r.between(1, 4)):
                ty = r.pick(shapes)()
                m = self.fresh('m')
                default = None
                if i > 0 and r.chance(0.5):
                    # in terms of the methods before it
                    default = self.method_body(m, ty, env)
                methods.append((m, ty, default))
                self.methods.append((name, m, ty))
            own = self.methods[-len(methods):]
            for t, need in self.instance_types():
                self.instance(c, own, t, need)

    def method_body(self, name, ty, env, d=3):
        def make():
            self.budget = 25
            args, ret = fun_parts(ty)
            ps = self.params(args, env, lambda t: self.param(t, env))
            dec = E('fun', ty, [self.clause(ps, ret, env, d)] if r.chance(0.6) or not args else
                    self.alternatives(args, ret, env, d, 'clause'),
                    {'name': name, 'shape': 'plain', 'sig': True, 'method': True,
                     'tyvars': []})
            return None, dec
        r = self.rng
        try:
            return self.sound(make, None)[1]
        except NoExpr:
            return None

    def instance_types(self):
        r = self.rng
        ts = [('Int', None)]
        for x in self.p.datas:
            if r.chance(0.7):
                ts.append((x.type, 'own' if x.vars else None))
        if r.chance(0.6):
            ts.append((lst(('v', 'a')), 'own'))
        if r.chance(0.4):
            ts.append((maybe(('v', 'a')), 'own'))
        if r.chance(0.3):
            ts.append(((',', ('v', 'a'), ('v', 'b')), 'own'))
        if r.chance(0.3):
            ts.append((r.pick(['Bool', 'Integer', 'Char']), None))
        return ts

    def instance(self, c, own, t, need):
        r = self.rng
        if c.sup and not self.has(c.sup, t, Env(classes={v: [c.name] for v in tyvars(t)})):
            return
        env = Env(classes={v: [c.name] for v in tyvars(t)})
        bodies = []
        saved = self.methods
        # a body may use the class at the types that have it already, and at
        # its own type the methods before it
        for i, (_, m, ty) in enumerate(own):
            default = c.methods[i][2]
            if default and r.chance(0.6):
                continue
            self.methods = [x for x in saved if x[0] != c.name] + own
            body = self.method_body(m, subst(ty, {'a': t}), env)
            if body is None:
                # no value of the type variable's: a plain one
                self.methods = saved
                return
            bodies.append(body)
        self.methods = saved
        self.instances.append((c.name, t, c.name if need else None))
        self.p.instances.append(Instance(c.name, t, c.name, bodies))

    # ------------------------------------------------------------ programs

    def sound(self, make, env):
        """MAKE's declaration, made again until its bounds are right."""
        for i in range(30):
            budget = self.budget
            try:
                f, dec = make()
                self.check(dec)
                return f, dec
            except (Reject, NoExpr):
                self.budget = max(4, budget - 2 * i)
        raise NoExpr

    def check(self, dec):
        b = Bounds(self.table)
        b.funs = dict(self.costs)
        b.function(dec, {})
        self.last = b.funs[dec.data['name']]

    def program(self):
        r = self.rng
        p = self.p
        self.costs = {}
        self.table = p.table()
        if r.chance(0.12 * self.w['monad'] + 0.03):
            p.texts.append(ST_TEXT)
            p.typed += [('getSt', ('D', 'St', 'Int')), ('putSt', fn('Int', ('D', 'St', '()'))),
                        ('evalSt', fn('Int', ST, ('v', 'a')))]
        if r.chance(0.12):
            p.texts.append(V2_TEXT)
        if r.chance(0.1):
            p.texts.append(MAX_TEXT)
        for _ in range(r.weighted([(1, 0), (3, 0), (3, 0), (1, 0)])):
            self.datatype()
        if r.chance(0.3 * min(self.w['class'], 1.8)):
            self.classes()
        self.palette = ['Int'] + [self.type(2) for _ in range(r.between(2, 4))] + \
            [d.type if not d.vars else ('D', d.name, 'Int') for d in p.datas[:2]]
        size = r.pick([14, 22, 22, 32, 45])
        for _ in range(r.between(2, 6)):
            def make():
                self.budget = size
                return self.function(Env(), r.between(2, 4))
            count = self.count
            try:
                f, dec = self.sound(make, None)
            except NoExpr:
                self.count = max(self.count, count)
                continue
            self.costs[f.name] = self.last
            self.globals.append(f)
            p.funs.append(dec)
        env = Env()
        for f in self.globals:
            for _ in range(r.between(1, 2)):
                self.output(lambda: self.call(f, {}, len(f.args), env, 2))
        for _ in range(r.between(0, 2)):
            self.output(lambda: self.gen(self.type(2), env, 4))
        p.imports = sorted(self.needed())
        return p

    def output(self, make):
        r = self.rng
        for _ in range(20):
            self.budget = 16
            try:
                e = make()
                if not self.has('Show', e.ty, Env()):
                    continue
                how = 'print'
                if e.ty == STRING and r.chance(0.6):
                    how = 'putStrLn'
                elif e.ty[0] == '[]' and e.ty != STRING and r.chance(0.2):
                    how = 'mapM_ print'
                s = E('print', '()', [e], how)
                b = Bounds(self.table)
                b.funs = dict(self.costs)
                b.expr(e, {})
                self.p.prints.append(s)
                return
            except (Reject, NoExpr):
                pass

    def needed(self):
        """The imports whose names the program uses."""
        names = {'Data.List': ['sort', 'nub', "foldl'", 'partition', 'find'],
                 'Data.Char': ['ord', 'chr', 'toUpper', 'toLower', 'isDigit', 'isAlpha',
                               'isUpper'],
                 'Data.Maybe': ['fromMaybe', 'mapMaybe'],
                 'Data.Bits': ['.&.', '.|.', 'xor', 'shiftR']}
        used = {}

        def walk(e):
            if e.kind in ('prim', 'op'):
                used[e.data] = True
            for k in e.kids:
                walk(k)
        for x in self.p.funs + self.p.prints:
            walk(x)
        for i in self.p.instances:
            for m in i.methods:
                walk(m)
        for c in self.p.classes:
            for m in c.methods:
                if m[2]:
                    walk(m[2])
        return [m for m in names if any(n in used for n in names[m])]


def functor_text(d):
    """Functor and Foldable instances of the one-parameter type D."""
    a = ('v', 'a')

    def names(c):
        return ['x%d' % i for i in range(len(c.fields))]

    def left(c):
        return '(' + ' '.join([con(c)] + names(c)) + ')'

    def con(c):
        return '(' + c.name + ')' if c.name[0] == ':' else c.name
    out = ['instance Functor %s where' % d.name]
    for c in d.cons:
        parts = [('(f %s)' if f == a else '(fmap f %s)' if d.is_self(f) else '%s') % n
                 for f, n in zip(c.fields, names(c))]
        out.append('  fmap f %s = %s' % (left(c), ' '.join([con(c)] + parts)))
    out += ['', 'instance Foldable %s where' % d.name]
    for c in d.cons:
        e = 'z'
        for f, n in reversed(list(zip(c.fields, names(c)))):
            if f == a:
                e = 'f %s (%s)' % (n, e)
            elif d.is_self(f):
                e = 'foldr f (%s) %s' % (e, n)
        out.append('  foldr f z %s = %s' % (left(c), e))
    return '\n'.join(out) + '\n'


def generate(seed, index):
    """Program number INDEX of SEED (a program that cannot be finished is
    drawn again)."""
    for attempt in range(50):
        g = Gen('%s/%s/%s' % (seed, index, attempt))
        try:
            p = g.program()
            p.text()
            if p.prints:
                return p
        except (Reject, NoExpr):
            pass
    raise RuntimeError('no program for seed %s, index %s' % (seed, index))


if __name__ == '__main__':
    import sys
    print(generate(sys.argv[1], sys.argv[2]).text(), end='')
