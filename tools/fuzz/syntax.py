"""The fuzzer's Haskell programs as trees: types, nodes, the bounds analysis
that keeps them small, and the printer.

A node E has a kind, a type, sub-nodes (kids) and other data, so that the
generator (generate.py) can build programs and the reducer (reduce.py) can cut
them, and both print the same way.

Bounds.  Yale's Int has 63 bits and GHC's 64, so no Int may leave +-2^62, and
no program may run long or build large values.  Nothing is filtered after the
fact: analysis (class Bounds) estimates every expression and marks the ones
the printer must cut down (`rem` 1009, take 40, ...).  Let M be the largest
number held by any variable.  An estimate (s, c, r) of a number means that it
is at most s*M + c, and at most r in absolute value when M is at most RB.
Wherever a value reaches a variable (an argument, a function's result, a
constructor field), it is cut unless s <= 1 and c <= TOL: so M grows by at
most TOL per step, by addition only, and stays far below RB.  Lengths and
sizes are estimated in the same way, as (s, c) with the coefficients of the
recursive calls' results, which tell linear recursion from exponential.
"""

INF = 10 ** 9


# ---------------------------------------------------------------- types
# 'Int' 'Integer' 'Double' 'Bool' 'Char' 'Ordering' '()'; ('v', a);
# ('[]', t); (',', t, ...); ('->', t, u); ('D', name, t, ...), which is also
# Maybe and Either

STRING = ('[]', 'Char')


def lst(t):
    return ('[]', t)


def fn(*ts):
    t = ts[-1]
    for a in reversed(ts[:-1]):
        t = ('->', a, t)
    return t


def maybe(t):
    return ('D', 'Maybe', t)


def either(a, b):
    return ('D', 'Either', a, b)


def is_fun(t):
    return t[0] == '->'


def fun_parts(t):
    args = []
    while t[0] == '->':
        args.append(t[1])
        t = t[2]
    return args, t


def subst(t, s):
    if isinstance(t, str):
        return t
    if t[0] == 'v':
        return s.get(t[1], t)
    if t[0] == 'D':
        return ('D', t[1]) + tuple(subst(x, s) for x in t[2:])
    return (t[0],) + tuple(subst(x, s) for x in t[1:])


def subtypes(t):
    yield t
    if not isinstance(t, str) and t[0] != 'v':
        for x in t[2 if t[0] == 'D' else 1:]:
            yield from subtypes(x)


def tyvars(t):
    out = []
    for x in subtypes(t):
        if x[0] == 'v' and x[1] not in out:
            out.append(x[1])
    return out


def match(pattern, t, s):
    """Extend the substitution S so that PATTERN becomes T, or return None."""
    if isinstance(pattern, str):
        return s if pattern == t else None
    if pattern[0] == 'v':
        if pattern[1] in s:
            return s if s[pattern[1]] == t else None
        s = dict(s)
        s[pattern[1]] = t
        return s
    if isinstance(t, str) or t[0] != pattern[0] or len(t) != len(pattern):
        return None
    for a, b in zip(pattern[1:], t[1:]):
        if pattern[0] == 'D' and a is pattern[1]:
            if a != b:
                return None
            continue
        s = match(a, b, s)
        if s is None:
            return None
    return s


def show_type(t, prec=0):
    if isinstance(t, str):
        return t
    k = t[0]
    if k == 'v':
        return t[1]
    if t == STRING:
        return 'String'
    if k == '[]':
        return '[' + show_type(t[1]) + ']'
    if k == ',':
        return '(' + ', '.join(show_type(x) for x in t[1:]) + ')'
    if k == '->':
        s = show_type(t[1], 1) + ' -> ' + show_type(t[2])
        return '(' + s + ')' if prec > 0 else s
    if len(t) == 2:
        return t[1]
    s = t[1] + ' ' + ' '.join(show_type(x, 2) for x in t[2:])
    return '(' + s + ')' if prec > 1 else s


NUMERIC = ('Int', 'Integer', 'Double')


def has_number(t):
    return any(x in NUMERIC for x in subtypes(t))


# ---------------------------------------------------------------- nodes

class E:
    """kind, type, kids, data; cut is set by Bounds: the printer cuts the value."""
    __slots__ = ('kind', 'ty', 'kids', 'data', 'cut')

    def __init__(self, kind, ty, kids=(), data=None):
        self.kind = kind
        self.ty = ty
        self.kids = list(kids)
        self.data = data
        self.cut = False

    def copy(self):
        e = E(self.kind, self.ty, [k.copy() for k in self.kids], self.data)
        return e

    def size(self):
        return 1 + sum(k.size() for k in self.kids)


class P:
    """A pattern: kind (var, wild, lit, con, rec, tuple, list, cons, as, lazy,
    bang), type, sub-patterns and data (a name, a literal, a constructor)."""
    __slots__ = ('kind', 'ty', 'kids', 'data')

    def __init__(self, kind, ty, kids=(), data=None):
        self.kind = kind
        self.ty = ty
        self.kids = tuple(kids)
        self.data = data

    def binds(self):
        out = [(self.data, self.ty)] if self.kind in ('var', 'as') else []
        for k in self.kids:
            out += k.binds()
        return out


class Con:
    def __init__(self, name, fields, labels=None, strict=(), infix=None):
        """INFIX is the fixity declaration of an infix constructor."""
        self.name = name
        self.fields = list(fields)
        self.labels = labels
        self.strict = tuple(strict)
        self.infix = infix


class Data:
    def __init__(self, name, vars, cons, derives, newtype=False):
        self.name = name
        self.vars = tuple(vars)
        self.cons = cons
        self.derives = list(derives)
        self.newtype = newtype
        self.type = ('D', name) + tuple(('v', v) for v in vars)
        self.recursive = any(self.is_self(f) for c in cons for f in c.fields)

    def is_self(self, t):
        return t[0] == 'D' and t[1] == self.name

    def fields_at(self, con, t):
        s = dict(zip(self.vars, t[2:]))
        return [subst(f, s) for f in con.fields]


MAYBE = Data('Maybe', ['a'], [Con('Nothing', []), Con('Just', [('v', 'a')])],
             ['Eq', 'Ord', 'Show'])
EITHER = Data('Either', ['a', 'b'], [Con('Left', [('v', 'a')]), Con('Right', [('v', 'b')])],
              ['Eq', 'Ord', 'Show'])


class Reject(Exception):
    """An expression whose size cannot be cut (a tree), or too costly."""


# ---------------------------------------------------------------- bounds

TOL = 2000                # what a number may grow by when a variable takes it
RB = 2 ** 30              # no variable's Int gets here
LIMIT = 2 ** 61           # no intermediate Int may
ZRB = 10 ** 40            # the same for Integer, where only time matters
ZLIMIT = 10 ** 3000
LEN = 40                  # M for lengths; where lists are cut
MAXCOST = 400000


def num(s, c, r):
    return (s, c, r)


ZERO = (0, 0, 0)
FULL = (1, 0, RB)


class A:
    """The bounds of a value: Int, Integer and Double parts, and size (s, c, q)
    where q are the coefficients of the recursive calls' results."""
    __slots__ = ('i', 'z', 'd', 's')

    def __init__(self, i=ZERO, z=ZERO, d=ZERO, s=(0, 0, ())):
        self.i, self.z, self.d, self.s = i, z, d, s

    def number(self, ty):
        return self.z if ty == 'Integer' else self.d if ty == 'Double' else self.i

    def with_number(self, ty, v):
        if ty == 'Integer':
            return A(self.i, v, self.d, self.s)
        if ty == 'Double':
            return A(self.i, self.z, v, self.s)
        return A(v, self.z, self.d, self.s)


def qadd(p, q):
    n = max(len(p), len(q))
    return tuple((p[i] if i < len(p) else 0) + (q[i] if i < len(q) else 0) for i in range(n))


def qmax(p, q):
    n = max(len(p), len(q))
    return tuple(max(p[i] if i < len(p) else 0, q[i] if i < len(q) else 0) for i in range(n))


def nmax(a, b):
    return (max(a[0], b[0]), max(a[1], b[1]), max(a[2], b[2]))


def nadd(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def smax(a, b):
    return (max(a[0], b[0]), max(a[1], b[1]), qmax(a[2], b[2]))


def sadd(a, b):
    return (a[0] + b[0], a[1] + b[1], qadd(a[2], b[2]))


def join(*xs):
    out = xs[0] if xs else A()
    for x in xs[1:]:
        out = A(nmax(out.i, x.i), nmax(out.z, x.z), nmax(out.d, x.d), smax(out.s, x.s))
    return out


VAR = A(FULL, (1, 0, ZRB), FULL, (1, 0, ()))
UNKNOWN = A(FULL, (1, 0, ZRB), FULL, (1, 3, ()))
SELF = [A(FULL, (1, 0, ZRB), FULL, (0, 0, tuple(int(i == j) for j in range(3))))
        for i in range(3)]


class Bounds:
    """Analyses a program's nodes, setting their cut marks.  DATAS maps type
    names to Data."""

    def __init__(self, datas):
        self.datas = datas
        self.funs = {}       # name: (size slope, size constant, cost)
        self.cost = 0
        self.mult = 1

    # -- cutting

    def limit(self, ty):
        return ZLIMIT if ty == 'Integer' else LIMIT

    def is_number(self, ty):
        return ty in NUMERIC or ty[0] == 'v'

    def cut(self, e):
        e.cut = True
        self.cost += self.mult
        if self.is_number(e.ty):
            return A().with_number(e.ty, (0, 1009, 1009) if e.ty != 'Integer'
                                   else (0, 1009, 10 ** 21))
        return VAR

    def settle(self, e, a, slope=1, const=3, recursive=False):
        """E's value A reaches a variable: cut it if it may have grown."""
        if self.is_number(e.ty):
            s, c, r = a.number(e.ty)
            if s > 1 or c > TOL:
                return self.cut(e)
            return a
        s, c, q = a.s
        over = (s > slope or (c > const and not (s == 0 and c <= LEN)) or
                any(x > 1 for x in q) or (recursive and any(q) and s > 0))
        if over:
            if e.ty[0] == '[]':
                return A(a.i, a.z, a.d, VAR.s) if self.cut(e) else a
            if any(self.sized(t) for t in subtypes(e.ty)):
                raise Reject('size')
        return a

    def sized(self, t):
        return t[0] == '[]' or (t[0] == 'D' and t[1] in self.datas and
                                self.datas[t[1]].recursive)

    def charge(self, n=1):
        self.cost += self.mult * n
        if self.cost > MAXCOST:
            raise Reject('cost')

    def times(self, n, thunk):
        self.mult *= n
        try:
            return thunk()
        finally:
            self.mult //= n

    # -- expressions

    def arg(self, e, env):
        return self.settle(e, self.expr(e, env))

    def expr(self, e, env):
        e.cut = False
        self.charge()
        return getattr(self, 'x_' + e.kind)(e, env)

    def x_lit(self, e, env):
        if e.ty in NUMERIC or e.ty[0] == 'v':
            n = int(abs(e.data)) + 1
            return A().with_number(e.ty, (0, n, n))
        if e.ty == STRING:
            return A(s=(0, len(e.data), ()))
        return A()

    def x_var(self, e, env):
        return env.get(e.data, VAR)

    def x_opaque(self, e, env):
        # fixed text whose value is known to be small
        return UNKNOWN

    def x_call(self, e, env):
        """data: (function name, recursion index or None)"""
        name, rec = e.data
        args = [self.arg(k, env) for k in e.kids]
        if rec is not None:
            return SELF[rec]
        slope, const, cost = self.funs.get(name, (1, 3, 300))
        if cost * self.mult > MAXCOST:
            raise Reject('cost')
        self.charge(cost)
        s, c, q = join(*args).s if args else (0, 0, ())
        return A(UNKNOWN.i, UNKNOWN.z, UNKNOWN.d,
                 (slope * max(s, 0 if s == 0 else 1), slope * c + const,
                  tuple(slope * x for x in q)))

    def x_apply(self, e, env):
        f = self.expr(e.kids[0], env)
        args = [self.arg(k, env) for k in e.kids[1:]]
        if e.kids[0].kind == 'lam' and args:
            return join(f, *args)
        self.charge(100)
        return join(UNKNOWN, f)

    def x_con(self, e, env):
        args = [self.arg(k, env) for k in e.kids]
        if not args:
            return A(s=(0, 1, ()))
        ty = fun_parts(e.ty)[1]
        d = self.datas[ty[1]]
        a = join(*args)
        if d.recursive:
            con = next(c for c in d.cons if c.name == e.data)
            s = (0, 1, ())
            for f, x in zip(con.fields, args):
                s = sadd(s, x.s) if d.is_self(f) else s
            a = join(A(a.i, a.z, a.d, s), A(s=a.s if not d.is_self(con.fields[0]) and
                                            not any(map(d.is_self, con.fields)) else (0, 0, ())))
        return a

    x_reccon = x_con

    def x_recupd(self, e, env):
        return join(self.expr(e.kids[0], env), *[self.arg(k, env) for k in e.kids[1:]])

    def x_field(self, e, env):
        return self.expr(e.kids[0], env)

    def x_op(self, e, env):
        o = e.data
        x, y = e.kids
        if o == ':':
            a, b = self.arg(x, env), self.expr(y, env)
            j = join(a, b)
            return A(j.i, j.z, j.d, smax(a.s, sadd(b.s, (0, 1, ()))))
        a, b = self.expr(x, env), self.expr(y, env)
        if o in ('+', '-'):
            if self.is_number(e.ty):
                r = nadd(a.number(e.ty), b.number(e.ty))
                if r[2] > self.limit(e.ty):
                    a, b = self.cut(x), self.cut(y)
                    r = nadd(a.number(e.ty), b.number(e.ty))
                return A().with_number(e.ty, r)
            return UNKNOWN
        if o == '*':
            if self.is_number(e.ty):
                m, n = a.number(e.ty), b.number(e.ty)
                if m[2] * n[2] > self.limit(e.ty):
                    m, n = self.cut(x).number(e.ty), self.cut(y).number(e.ty)
                if m[0] == 0 or n[0] == 0:
                    r = (m[0] * n[1] + m[1] * n[0], m[1] * n[1], m[2] * n[2])
                else:
                    r = (INF, 0, m[2] * n[2])
                return A().with_number(e.ty, r)
            return UNKNOWN
        if o == '/':
            return a
        if o == '++':
            j = join(a, b)
            return A(j.i, j.z, j.d, sadd(a.s, b.s))
        if o in ('div', 'mod', 'quot', 'rem'):
            # y is a non-zero literal or guarded (abs d + 1)
            if o in ('mod', 'rem') and y.kind == 'lit':
                n = int(abs(y.data))
                return A().with_number(e.ty, (0, n, n))
            r = nadd(a.number(e.ty), (0, 1, 1)) if o != 'rem' else a.number(e.ty)
            return A().with_number(e.ty, nmax(r, b.number(e.ty)))
        if o in ('==', '/=', '<', '<=', '>', '>='):
            self.charge(10)
            return A()
        return join(a, b)

    def x_neg(self, e, env):
        return self.expr(e.kids[0], env)

    def x_if(self, e, env):
        self.expr(e.kids[0], env)
        return join(self.expr(e.kids[1], env), self.expr(e.kids[2], env))

    def bindp(self, p, a, env):
        """ENV with the variables of the patterns P bound to values like A."""
        env = dict(env)
        for q in (p if isinstance(p, (list, tuple)) else [p]):
            for n, _ in q.binds():
                env[n] = a
        return env

    def x_case(self, e, env):
        a = self.expr(e.kids[0], env)
        a = A(a.i, a.z, a.d, a.s)
        return join(*[self.alternative(k, self.bindp(k.data, self.as_var(a), env))
                      for k in e.kids[1:]])

    def as_var(self, a):
        # a scrutinee's parts are held by variables, though never settled
        return a

    def alternative(self, e, env):
        """An alt, clause or let body: kids are the right side, then where
        declarations."""
        e.cut = False
        for d in e.kids[1:]:
            env = self.decl(d, env)
        return self.expr(e.kids[0], env)

    def x_guards(self, e, env):
        out = []
        for i in range(0, len(e.kids), 2):
            self.expr(e.kids[i], env)
            out.append(self.expr(e.kids[i + 1], env))
        return join(*out)

    def x_let(self, e, env):
        for d in e.kids[1:]:
            env = self.decl(d, env)
        return self.expr(e.kids[0], env)

    def x_lam(self, e, env):
        return self.settle(e.kids[0], self.expr(e.kids[0], self.bindp(e.data, VAR, env)))

    def x_tuple(self, e, env):
        return join(*[self.arg(k, env) for k in e.kids])

    def x_list(self, e, env):
        a = join(*[self.arg(k, env) for k in e.kids])
        return A(a.i, a.z, a.d, smax(a.s, (0, len(e.kids), ())))

    def x_range(self, e, env):
        """[a .. a + k], or [a, b ..] cut: data is k"""
        a = self.arg(e.kids[0], env)
        n = nadd(a.number(e.ty[1]), (0, e.data, e.data))
        return A(s=(0, e.data + 1, ())).with_number(e.ty[1], n)

    def x_comp(self, e, env):
        """data: statements ('gen', pattern) | ('guard',) | ('let', name)"""
        mult = self.mult
        size = (0, 1, ())
        gens = 0
        for stmt, k in zip(e.data, e.kids):
            if stmt[0] == 'gen':
                a = self.expr(k, env)
                self.mult *= LEN
                env = self.bindp(stmt[1], a, env)
                gens += 1
                size = a.s if gens == 1 else (INF, 0, a.s[2])
            elif stmt[0] == 'guard':
                self.expr(k, env)
            else:
                a = self.arg(k, env)
                env = dict(env)
                env[stmt[1]] = a
        a = self.arg(e.kids[-1], env)
        self.mult = mult
        return A(a.i, a.z, a.d, smax(size, a.s))

    def x_do(self, e, env):
        """data: statements ('bind', pattern) | ('let', name) | ('do',)"""
        mult = self.mult
        is_list = e.ty[0] == '[]'
        parts = []
        for stmt, k in zip(e.data, e.kids):
            a = self.arg(k, env)
            parts.append(a)
            if stmt[0] == 'bind':
                env = self.bindp(stmt[1], a, env)
                if is_list:
                    self.mult *= LEN
            elif stmt[0] == 'let':
                env = dict(env)
                env[stmt[1]] = a
        a = self.arg(e.kids[-1], env)
        self.mult = mult
        a = join(a, *parts)
        if is_list and len(e.data) > 0:
            a = A(a.i, a.z, a.d, (INF, 0, ()))
        return a

    def x_sect(self, e, env):
        """data: (operator, 'l' or 'r', argument type); an operator section"""
        o, _, t = e.data
        a = self.arg(e.kids[0], env)
        if o in ('+', '-'):
            r = nadd(VAR.number(e.ty[2]), a.number(e.ty[2]))
            if r[0] > 1 or r[1] > TOL:
                self.cut(e.kids[0])
            return UNKNOWN
        if o == '++':
            return A(s=(2, 0, ()))
        if o == ':':
            return A(a.i, a.z, a.d, (1, 1, ()))
        return UNKNOWN

    def x_ann(self, e, env):
        return self.expr(e.kids[0], env)

    def x_prim(self, e, env):
        name = e.data
        h = getattr(self, 'p_' + name.replace("'", '_').replace('.', '_'), None)
        if h:
            return h(e, env)
        kids = e.kids
        sizes = [self.expr(k, env) for k in kids]
        for k, a in zip(kids, sizes):
            if not is_fun(k.ty) and k.ty[0] != '[]':
                self.settle(k, a)
        self.charge(10)
        return join(A(), *sizes)

    def higher(self, e, env):
        """A list function with a function argument called once an element."""
        before = self.cost
        args = [self.times(LEN, lambda k=k: self.expr(k, env)) if is_fun(k.ty)
                else self.expr(k, env) for k in e.kids]
        self.charge(LEN if self.cost == before else 1)
        return join(*args)

    p_map = p_filter = p_all = p_any = p_takeWhile = p_dropWhile = higher
    p_zipWith = p_mapMaybe = p_span = p_partition = p_find = p_sortBy = higher
    p_zipWith3 = p_groupBy = p_foldMap = p_fmap = p_break = higher

    def fold(self, e, env):
        args = [self.times(LEN, lambda k=k: self.expr(k, env)) if is_fun(k.ty)
                else self.arg(k, env) if i == 1 and e.data != 'foldr1' else self.expr(k, env)
                for i, k in enumerate(e.kids)]
        self.charge(LEN)
        a = join(*args)
        return A(a.i, a.z, a.d, (4, 0, a.s[2]) if a.s[0] or a.s[1] else a.s)

    p_foldr = p_foldl = p_foldl_ = p_scanl = p_scanr = p_iterate = fold
    p_mapAccumL = p_mapAccumR = p_foldr1 = p_until = p_unfoldr = fold

    def p_concatMap(self, e, env):
        f = self.times(LEN, lambda: self.expr(e.kids[0], env))
        xs = self.expr(e.kids[1], env)
        a = join(f, xs)
        s = (max(1, f.s[1]) * xs.s[0], 0, xs.s[2]) if f.s[0] == 0 and f.s[1] <= 3 and \
            not f.s[2] else (INF, 0, ())
        return A(a.i, a.z, a.d, s)

    def p_concat(self, e, env):
        a = self.expr(e.kids[0], env)
        self.charge(LEN)
        return A(a.i, a.z, a.d, (INF, 0, a.s[2]))

    p_intercalate = p_unwords = p_unlines = p_concat

    def p_length(self, e, env):
        self.expr(e.kids[0], env)
        self.charge(LEN)
        return A((0, 500, 5000))

    def p_sum(self, e, env):
        a = self.expr(e.kids[-1], env)
        self.charge(LEN)
        s, c, r = a.number(e.ty)
        return A().with_number(e.ty, (INF, 0, r * 5000))

    def p_product(self, e, env):
        self.expr(e.kids[-1], env)
        self.charge(LEN)
        return A().with_number(e.ty, (INF, 0, ZLIMIT // 10))

    def small(n):
        def h(self, e, env):
            for k in e.kids:
                self.expr(k, env)
            self.charge(3)
            return A((0, n, n))
        return h

    p_ord = small(400)
    p_fromEnum = small(400)
    p_signum = small(1)
    p_elem = p_null = p_even = p_odd = p_not = small(1)

    def p_show(self, e, env):
        self.expr(e.kids[0], env)
        self.charge(20)
        return A(s=(0, 5, ()) if e.kids[0].ty in ('Bool', 'Int', 'Char') else (INF, 0, ()))

    def convert(self, e, env):
        # fromIntegral and friends: the argument is held to an Int's bounds
        k = e.kids[0]
        a = self.settle(k, self.expr(k, env))
        s, c, r = a.number(k.ty)
        return A().with_number(e.ty, (s, c + 1, RB + c))

    def p_fromIntegral(self, e, env):
        k = e.kids[0]
        if k.ty == 'Integer' and e.ty != 'Integer':
            self.expr(k, env)
            self.cut(k)
            k.cut = 'Int'       # to an Int's bounds, not an Integer's
            return A().with_number(e.ty, (0, 1009, 1009))
        return self.convert(e, env)

    p_toInteger = p_fromInteger = p_fromIntegral

    def p_truncate(self, e, env):
        return self.convert(e, env)

    p_round = p_floor = p_ceiling = p_truncate

    def p_seq(self, e, env):
        self.expr(e.kids[0], env)
        return self.expr(e.kids[1], env)

    def p_replicate(self, e, env):
        self.expr(e.kids[0], env)
        a = self.arg(e.kids[1], env)
        return A(a.i, a.z, a.d, smax(a.s, (0, 8, ())))

    def p_abs(self, e, env):
        return self.expr(e.kids[0], env)

    p_negate = p_id = p_fst = p_snd = p_abs

    # -- declarations

    def decl(self, d, env):
        """Analyse a declaration; the environment with its names."""
        d.cut = False
        if d.kind == 'val':
            a = self.arg(d.kids[0], env)
            return self.bindp(d.data['pat'], a, env)
        env = dict(env)
        env.pop(d.data['name'], None)
        self.function(d, env)
        return env

    def function(self, d, env, group=()):
        """data: name, shape ('plain', 'list', 'fuel', 'fuel2', 'tree');
        kids: clauses, alternatives whose data is a list of patterns."""
        shape = d.data['shape']
        depth = {'plain': 1, 'list': LEN, 'tree': LEN, 'fuel': 12, 'fuel2': 200}[shape]
        saved, self.cost = self.cost, 0
        mult, self.mult = self.mult, 1
        for f in (d,) + tuple(group):
            env.pop(f.data['name'], None)
            self.funs[f.data['name']] = (1, 3, 1)
        out = []
        try:
            for clause in d.kids:
                a = self.alternative(clause, self.bindp(clause.data, VAR, env))
                target = clause.kids[0]
                rec = shape != 'plain'
                parts = [target]
                if target.kind == 'guards':
                    parts = target.kids[1::2]
                    for p in parts:
                        # each right side is settled by itself
                        self.settle_again(p, a, rec)
                    a = self.after(parts, a)
                else:
                    a = self.settle(target, a, slope=3, const=10, recursive=rec)
                out.append(a)
            cost = self.cost * depth
        finally:
            self.cost, self.mult = saved, mult
        if cost > MAXCOST:
            raise Reject('cost')
        s, c, q = join(*out).s
        if any(q) or d.data.get('acc'):
            s = max(s, 1) + (min(c, 10) if c <= LEN else 1) + (3 if d.data.get('acc') else 0)
        self.funs[d.data['name']] = (min(s, 14), min(c, LEN), cost)
        self.charge()

    def settle_again(self, p, a, rec):
        self.settle(p, a, slope=3, const=10, recursive=rec)

    def after(self, parts, a):
        if any(p.cut for p in parts):
            return VAR
        return a


# ---------------------------------------------------------------- printing

OPS = {'.': (9, 'r'), '*': (7, 'l'), '/': (7, 'l'), 'div': (7, 'l'), 'mod': (7, 'l'),
       'quot': (7, 'l'), 'rem': (7, 'l'), '+': (6, 'l'), '-': (6, 'l'), ':': (5, 'r'),
       '++': (5, 'r'), '==': (4, 'n'), '/=': (4, 'n'), '<': (4, 'n'), '<=': (4, 'n'),
       '>': (4, 'n'), '>=': (4, 'n'), 'elem': (4, 'n'), '&&': (3, 'r'), '||': (2, 'r'),
       '$': (0, 'r'), '$!': (0, 'r'), 'seq': (0, 'r'), '<>': (6, 'r'), 'max': (9, 'l'),
       'min': (9, 'l'), '.&.': (7, 'l'), '.|.': (5, 'l'), 'xor': (6, 'l'), '<$>': (4, 'l'),
       '<*>': (4, 'l'), '>>=': (1, 'l')}

# the result type is not fixed by the arguments
VAGUE = {'fromIntegral', 'fromInteger', 'truncate', 'round', 'floor', 'ceiling', 'toEnum',
         'minBound', 'maxBound', 'mempty', 'read', 'return', 'pure'}


def op_text(o):
    return '`' + o + '`' if o[0].isalpha() else o


def con_text(name):
    return '(' + name + ')' if name[0] == ':' else name


def literal(ty, v):
    if ty == 'Char':
        return "'" + char_text(v, "'") + "'"
    if ty == STRING:
        out = '"'
        for i, c in enumerate(v):
            t = char_text(c, '"')
            if t[0] == '\\' and t[1:].isdigit() and i + 1 < len(v) and v[i + 1].isdigit():
                t += '\\&'
            out += t
        return out + '"'
    if ty == 'Double':
        return repr(float(v))
    return str(v)


def char_text(c, quote):
    if c in (quote, '\\'):
        return '\\' + c
    if c == '\n':
        return '\\n'
    if c == '\t':
        return '\\t'
    return c if ' ' <= c <= '~' else '\\' + str(ord(c))


class Printer:
    """Prints nodes as blocks: lists of lines.  KNOWN says whether the context
    fixes an expression's type; where it does not, literals and empty lists
    get a signature, so that no type is ambiguous."""

    def __init__(self, datas):
        self.instance = False       # printing an instance's methods
        self.datas = datas
        self.scoped = False        # a type variable in scope was named
        self.unsigned = set()      # variables bound without a signature
        self.flags = {}            # functions with one: see typed

    # -- blocks

    def cat(self, *parts):
        out = ['']
        for p in parts:
            if isinstance(p, str):
                p = [p]
            pad = ' ' * len(out[-1])
            out[-1] += p[0]
            out += [pad + line if line else line for line in p[1:]]
        return out

    def paren(self, b, yes=True):
        return self.cat('(', b, ')') if yes else b

    def indent(self, b, n):
        return [' ' * n + line for line in b]

    def commas(self, blocks):
        out = []
        for i, b in enumerate(blocks):
            if i:
                out.append(', ')
            out.append(b)
        return out

    # -- patterns

    def pat(self, p, prec=0):
        k = p.kind
        if k == 'var':
            return p.data
        if k == 'wild':
            return '_'
        if k == 'lit':
            s = literal(p.ty, p.data)
            return '(' + s + ')' if s[0] == '-' and prec > 0 else s
        if k == 'as':
            return p.data + '@' + self.pat(p.kids[0], 11)
        if k == 'lazy':
            return '~' + self.pat(p.kids[0], 11)
        if k == 'bang':
            return '!' + self.pat(p.kids[0], 11)
        if k == 'tuple':
            return '(' + ', '.join(self.pat(x) for x in p.kids) + ')'
        if k == 'list':
            return '[' + ', '.join(self.pat(x) for x in p.kids) + ']'
        if k == 'cons':
            s = self.pat(p.kids[0], 6) + ' : ' + self.pat(p.kids[1], 5)
            return '(' + s + ')' if prec > 5 else s
        if k == 'rec':
            con, labels = p.data
            return con + ' { ' + ', '.join(
                f + ' = ' + self.pat(x) for f, x in zip(labels, p.kids)) + ' }' \
                if labels else con + ' {}'
        name = p.data
        if not p.kids:
            return name
        if name[0] == ':':
            s = self.pat(p.kids[0], 10) + ' ' + name + ' ' + self.pat(p.kids[1], 10)
            return '(' + s + ')' if prec > 0 else s
        s = name + ' ' + ' '.join(self.pat(x, 11) for x in p.kids)
        return '(' + s + ')' if prec >= 10 else s

    # -- expressions

    def expr(self, e, prec=0, known=True):
        if e.cut:
            return self.cut(e, prec, known)
        return getattr(self, 'x_' + e.kind)(e, prec, known)

    def cut(self, e, prec, known):
        how = e.cut
        e.cut = False
        try:
            if e.ty[0] == '[]':
                b = self.cat('take 40 ', self.expr(e, 11, known))
                return self.paren(b, prec >= 11)
            if e.ty == 'Double':
                b = self.cat('max (-999.5) (min 999.5 ', self.expr(e, 11, known), ')')
                return self.paren(b, prec >= 11)
            if self.instance and e.ty[0] == 'v':
                raise Reject()      # its context has no Integral for `rem`
            n = '1009' if e.ty != 'Integer' or how == 'Int' else '1000000000000000000039'
            o = 'mod' if e.kind == 'op' and e.data == '*' else 'rem'
            b = self.cat(self.expr(e, 8, known), ' `' + o + '` ' + n)
            return self.paren(b, prec > 7)
        finally:
            e.cut = how

    def annotate(self, b, ty):
        if tyvars(ty):
            self.scoped = True
        return self.cat('(', b, ' :: ' + show_type(ty) + ')')

    def vague(self, e, b, prec, known, needs):
        """B of precedence NEEDS, with a signature if its type is not known."""
        if not known:
            return self.annotate(b, e.ty)
        return self.paren(b, prec > needs)

    def x_lit(self, e, prec, known):
        s = literal(e.ty, e.data)
        if not known and (e.ty in NUMERIC or e.ty[0] == 'v'):
            return self.annotate([s], e.ty)
        return self.paren([s], s[0] == '-' and prec > 6)

    def x_var(self, e, prec, known):
        if e.data in self.unsigned and not known:
            return self.annotate([e.data], e.ty)
        return [e.data]

    def x_opaque(self, e, prec, known):
        return self.vague(e, [e.data], prec, known, 0)

    def juxt(self, head, kids, prec, flags):
        if not kids:
            return [head]
        parts = [head]
        for k, f in zip(kids, flags):
            parts += [' ', self.expr(k, 11, f)]
        return self.paren(self.cat(*parts), prec > 10)

    def x_call(self, e, prec, known):
        name = e.data[0]
        flags = self.flags.get(name)
        if flags is None:
            # a function without a signature: nothing is known of its type
            b = self.juxt(name, e.kids, prec if known else 0, [False] * len(e.kids))
            return b if known else self.annotate(b, e.ty)
        args, vars_of, own = flags
        given = [v for vs in vars_of[:len(e.kids)] for v in vs]
        fixed = all(v in given for v in own)
        b = self.juxt(name, e.kids, prec if known or fixed else 0, args)
        return b if known or fixed else self.annotate(b, e.ty)

    def x_apply(self, e, prec, known):
        f = e.kids[0]
        if f.kind == 'lam':
            b = self.cat(self.lam(f, 11, False, known), *sum(
                [[' ', self.expr(k, 11, False)] for k in e.kids[1:]], []))
        else:
            b = self.cat(self.expr(f, 10, known), *sum(
                [[' ', self.expr(k, 11, True)] for k in e.kids[1:]], []))
        return self.paren(b, prec > 10)

    def con_info(self, e, known):
        args, ty = fun_parts(e.ty)
        d = self.datas[ty[1]]
        con = next(c for c in d.cons if c.name == e.data)
        flags = [known or not tyvars(f) for f in con.fields]
        fixed = all(any(v in tyvars(f) for f in con.fields[:len(e.kids)]) for v in d.vars)
        return con, flags, known or fixed

    def x_con(self, e, prec, known):
        if isinstance(e.ty, str):
            return [e.data]
        con, flags, fixed = self.con_info(e, known)
        if con.infix and len(e.kids) == 2:
            b = self.cat(self.expr(e.kids[0], 10, flags[0]), ' ' + con.name + ' ',
                         self.expr(e.kids[1], 10, flags[1]))
            if not fixed:
                return self.annotate(b, e.ty)
            return self.paren(b, prec > 0)
        b = self.juxt(con_text(con.name), e.kids, prec if fixed else 0, flags)
        return b if fixed else self.annotate(b, e.ty)

    def x_reccon(self, e, prec, known):
        con, flags, fixed = self.con_info(e, known)
        fs = [self.cat(n + ' = ', self.expr(k, 0, f))
              for n, k, f in zip(con.labels, e.kids, flags)]
        b = self.cat(con.name + ' { ', *self.commas(fs), ' }')
        return self.paren(b, prec > 10) if fixed else self.annotate(b, e.ty)

    def x_recupd(self, e, prec, known):
        fs = [self.cat(n + ' = ', self.expr(k, 0, False)) for n, k in zip(e.data, e.kids[1:])]
        b = self.cat(self.expr(e.kids[0], 11, False), ' { ', *self.commas(fs), ' }')
        return self.paren(b, prec > 10)

    def x_field(self, e, prec, known):
        return self.juxt(e.data, e.kids, prec, [False])

    def x_op(self, e, prec, known):
        p, assoc = OPS[e.data]
        x, y = e.kids
        o = e.data
        if o in ('==', '/=', '<', '<=', '>', '>=', 'elem'):
            kx, ky = False, True
            if x.kind == 'list' and not x.kids or x.kind in ('lit', 'con'):
                kx, ky = True, False
        elif o in ('&&', '||', '/'):
            kx = ky = True
            if o == '/':
                kx = known
        elif o == '$' or o == '$!':
            kx, ky = known, False
        elif o == 'seq' or o == '>>=':
            kx, ky = False, known
        elif o == '.':
            kx, ky = known, False
        else:
            kx, ky = known, True
            if not known and x.kind in ('lit',) and y.kind != 'lit':
                kx, ky = True, False
        b = self.cat(self.expr(x, p if assoc == 'l' else p + 1, kx), ' ' + op_text(o) + ' ',
                     self.expr(y, p if assoc == 'r' else p + 1, ky))
        return self.paren(b, prec > p)

    def x_neg(self, e, prec, known):
        return self.paren(self.cat('- ', self.expr(e.kids[0], 7, known)), prec > 6)

    def x_if(self, e, prec, known):
        c, t, f = e.kids
        c, t, f = self.expr(c), self.expr(t, 0, known), self.expr(f, 0, True)
        if len(c) + len(t) + len(f) == 3 and len(c[0]) + len(t[0]) + len(f[0]) < 70:
            b = self.cat('if ', c, ' then ', t, ' else ', f)
        else:
            b = self.cat('if ', c) + self.cat('  then ', t) + self.cat('  else ', f)
        return self.paren(b, prec > 0)

    def alternative(self, e, head, arrow, known):
        """HEAD ARROW right side, where declarations."""
        rhs = e.kids[0]
        if rhs.kind == 'guards':
            b = [head] + self.indent(self.guards(rhs, arrow, known), 2)
        else:
            r = self.expr(rhs, 0, known)
            b = self.cat(head + ' ' + arrow + ' ', r)
        if len(e.kids) > 1:
            b = b + ['  where'] + self.indent(self.decls(e.kids[1:]), 4)
        return b

    def guards(self, e, arrow, known):
        out = []
        for i in range(0, len(e.kids), 2):
            g = self.expr(e.kids[i])
            out += self.cat('| ', g, ' ' + arrow + ' ', self.expr(e.kids[i + 1], 0,
                                                                known or i > 0))
        return out

    def x_case(self, e, prec, known):
        b = self.cat('case ', self.expr(e.kids[0], 0, False), ' of')
        for i, k in enumerate(e.kids[1:]):
            b += self.indent(self.alternative(k, self.pat(k.data, 1 if k.data.kind == 'lit'
                                                          else 0), '->', known or i > 0), 2)
        return self.paren(b, prec > 0)

    def x_let(self, e, prec, known):
        b = self.cat('let ', self.decls(e.kids[1:]))
        b += self.cat('in ', self.expr(e.kids[0], 0, known))
        return self.paren(b, prec > 0)

    def lam(self, e, prec, params, result):
        ps = []
        for p in e.data:
            s = self.pat(p, 11)
            if not params and (has_number(p.ty) or tyvars(p.ty)) and p.kind != 'bang':
                self.scoped = True
                s = '(' + self.pat(p) + ' :: ' + show_type(p.ty) + ')'
            ps.append(s)
        b = self.cat('\\' + (' ' if ps[0][0] in '!~' else '') + ' '.join(ps) + ' -> ', self.expr(e.kids[0], 0, result))
        return self.paren(b, prec > 0)

    def x_lam(self, e, prec, known):
        return self.lam(e, prec, known, known)

    def x_tuple(self, e, prec, known):
        return self.cat('(', *self.commas([self.expr(k, 0, known) for k in e.kids]), ')')

    def x_list(self, e, prec, known):
        if not e.kids:
            return ['[]'] if known else self.annotate(['[]'], e.ty)
        return self.cat('[', *self.commas([self.expr(k, 0, known or i > 0)
                                           for i, k in enumerate(e.kids)]), ']')

    def x_range(self, e, prec, known):
        a = e.kids[0]
        n = e.data
        if a.kind == 'lit' and not a.cut:
            return self.cat('[', self.expr(a, 0, known), ' .. ' + str(a.data + n) + ']')
        b = self.cat('take ' + str(n + 1) + ' [', self.expr(a, 0, known), ' ..]')
        return self.paren(b, prec > 10)

    def x_comp(self, e, prec, known):
        # (a case's guards would run on into the bar)
        parts = ['[', self.expr(e.kids[-1], 1, known), ' | ']
        ss = []
        for stmt, k in zip(e.data, e.kids):
            if stmt[0] == 'gen':
                ss.append(self.cat(self.pat(stmt[1]) + ' <- ', self.expr(k, 0, False)))
            elif stmt[0] == 'guard':
                ss.append(self.expr(k, 1))
            else:
                ss.append(self.cat('let ' + stmt[1] + ' = ', self.expr(k, 1, False)))
        return self.cat(*parts, *self.commas(ss), ']')

    def x_do(self, e, prec, known):
        b = []
        for stmt, k in zip(e.data, e.kids):
            if stmt[0] == 'bind':
                b += self.cat(self.pat(stmt[1]) + ' <- ', self.expr(k, 0, False))
            elif stmt[0] == 'let':
                b += self.cat('let ' + stmt[1] + ' = ', self.expr(k, 0, False))
            else:
                b += self.cat(self.statement(k, False))
        b += self.statement(e.kids[-1], known)
        return self.vague(e, self.cat('do ', b), prec, known, 0)

    def statement(self, e, known):
        """An expression as a statement: one that begins with let would be
        read as the statement let."""
        b = self.expr(e, 0, known)
        return self.paren(b) if b[0].startswith('let ') else b

    def x_sect(self, e, prec, known):
        o, side, t = e.data
        if not known:
            return self.annotate(self.x_sect(e, 0, True), e.ty)
        p = OPS[o][0]
        x = self.expr(e.kids[0], p + 1, True)
        return self.cat('(', x, ' ' + op_text(o) + ')') if side == 'l' else \
            self.cat('(' + op_text(o) + ' ', x, ')')

    def x_ann(self, e, prec, known):
        return self.annotate(self.expr(e.kids[0]), e.ty)

    # flags of a primitive's arguments: k as the context, t known, f not,
    # l a lambda whose parameters are fixed by the other arguments
    ARGS = {'map': 'lf', 'filter': 'tk', 'foldr': 'tkf', 'foldl': 'tkf', "foldl'": 'tkf',
            'concatMap': 'lf', 'zipWith': 'lff', 'zipWith3': 'lfff', 'reverse': 'k',
            'take': 'tk', 'drop': 'tk', 'abs': 'k', 'negate': 'k', 'max': 'kt', 'min': 'kt',
            'signum': 'k', 'sum': 'f', 'product': 'f', 'gcd': 'kt', 'maybe': 'klf',
            'either': 'ltf', 'id': 'k', 'replicate': 'tk', 'sort': 'k', 'nub': 'k',
            'takeWhile': 'tk', 'dropWhile': 'tk', 'fromMaybe': 'kt', 'all': 'tf', 'any': 'tf',
            'find': 'tk', 'mapMaybe': 'lf', 'tail': 'k', 'last': 'f', 'iterate': 'tk',
            'partition': 'tf', 'span': 'tf', 'break': 'tf', 'even': 'f', 'odd': 'f',
            'fmap': 'lf', 'until': 'ttk', 'subtract': 'kt', 'shiftR': 'kt', 'sortBy': 'tk',
            'groupBy': 'tf'}

    def x_prim(self, e, prec, known):
        name = e.data
        flags = self.ARGS.get(name, 'f' * len(e.kids))
        needs = not known and name in VAGUE
        parts = [name]
        for k, f in zip(e.kids, flags):
            parts.append(' ')
            if f == 'l':
                if k.kind == 'lam':
                    parts.append(self.lam(k, 11, True, known))
                else:
                    parts.append(self.expr(k, 11, known))
            else:
                parts.append(self.expr(k, 11, known if f == 'k' else f == 't'))
        b = self.cat(*parts)
        if needs:
            return self.annotate(b, e.ty)
        return self.paren(b, prec > 10 and len(e.kids) > 0)

    # -- declarations

    def signature(self, d):
        cs = d.data.get('constraints') or []
        ctx = ''
        if cs:
            ctx = cs[0] if len(cs) == 1 else '(' + ', '.join(cs) + ')'
            ctx += ' => '
        return ctx, show_type(d.ty)

    def declare(self, d):
        """Note how calls of D's functions are to be printed."""
        if d.kind == 'val':
            if not d.data['sig']:
                for n, _ in d.data['pat'].binds():
                    self.unsigned.add(n)
            return
        name = d.data['name']
        if d.data.get('method'):
            return          # known from its class
        if not d.data['sig']:
            self.flags.pop(name, None)
            return
        own = d.data.get('tyvars') or []
        self.typed(name, d.ty, own)

    def typed(self, name, ty, own):
        """NAME has the signature TY, polymorphic in the type variables OWN."""
        args = [[v for v in tyvars(a) if v in own] for a in fun_parts(ty)[0]]
        self.flags[name] = ([not a for a in args], args, own)

    def decls(self, ds):
        for d in ds:
            self.declare(d)
        out = []
        for d in ds:
            out += self.decl(d)
        return out

    def decl(self, d, top=False):
        if d.kind == 'val':
            p = d.data['pat']
            out = []
            if d.data['sig']:
                if tyvars(p.ty):
                    self.scoped = True
                out.append(p.data + ' :: ' + show_type(p.ty))
            return out + self.cat(self.pat(p) + ' = ', self.expr(d.kids[0], 0, d.data['sig']))
        out = []
        name = d.data['name']
        self.declare(d)
        saved = self.scoped
        self.scoped = False
        for c in d.kids:
            ps = [self.pat(p, 11) for p in c.data]
            if d.data.get('infix') and len(ps) == 2:
                head = ps[0] + ' ' + op_text(name) + ' ' + ps[1]
            else:
                head = ' '.join([name] + ps)
            if c.kids[0].kind != 'guards' and top and c.kids[0].kind in (
                    'case', 'let', 'if') and c.data:
                b = [head + ' ='] + self.indent(self.expr(c.kids[0]), 2)
                if len(c.kids) > 1:
                    b += ['  where'] + self.indent(self.decls(c.kids[1:]), 4)
                out += b
            else:
                out += self.alternative(c, head, '=', d.data['sig'])
        if d.data['sig'] and not d.data.get('method'):
            ctx, ty = self.signature(d)
            forall = ''
            if any(v not in (d.data.get('tyvars') or []) for v in tyvars(d.ty)):
                saved = True
            if self.scoped and d.data.get('tyvars'):
                forall = 'forall ' + ' '.join(d.data['tyvars']) + '. '
            out.insert(0, name + ' :: ' + forall + ctx + ty)
        self.scoped = self.scoped or saved
        return out


class Class:
    """A class with one parameter a; methods are (name, type, default or None)."""

    def __init__(self, name, sup, methods):
        self.name, self.sup, self.methods = name, sup, methods


class Instance:
    """An instance: its context is one class applied to each of vars."""

    def __init__(self, cls, ty, context, methods):
        self.cls, self.ty, self.context, self.methods = cls, ty, context, methods


class Program:
    """A whole program.  datas: Data; texts: fixed declarations; signatures:
    (name, type) of the functions the texts define; prints: the statements of
    main, E of type () whose data is the function applied to the value."""

    def __init__(self):
        self.imports = []
        self.datas = []
        self.texts = []
        self.typed = []
        self.classes = []
        self.instances = []
        self.funs = []
        self.prints = []

    def copy(self):
        p = Program()
        p.__dict__.update({k: list(v) for k, v in self.__dict__.items()})
        return p

    def table(self):
        return {d.name: d for d in [MAYBE, EITHER] + self.datas}

    def analyse(self):
        """Set the cut marks.  Raises Reject."""
        b = Bounds(self.table())
        for c in self.classes:
            for _, _, default in c.methods:
                if default:
                    b.function(default, {})
        for i in self.instances:
            for m in i.methods:
                b.function(m, {})
        for c in self.classes:
            for name, _, _ in c.methods:
                b.funs[name] = (1, 3, 300)
        for f in self.funs:
            b.function(f, {}, [g for g in self.funs if g is not f and
                               g.data.get('group') and g.data.get('group') == f.data.get('group')])
        for e in self.prints:
            b.cost = 0
            b.expr(e.kids[0], {})
        return b

    def text(self):
        self.analyse()
        p = Printer(self.table())
        for c in self.classes:
            for name, ty, _ in c.methods:
                p.typed(name, ty, ['a'])
        for name, ty in self.typed:
            p.typed(name, ty, tyvars(ty))
        for f in self.funs:
            p.declare(f)
        out = []
        for t in self.texts:
            out += t.rstrip('\n').split('\n') + ['']
        for d in self.datas:
            out += show_data(d) + ['']
        for c in self.classes:
            out.append('class ' + (c.sup + ' a => ' if c.sup else '') + c.name + ' a where')
            for name, ty, default in c.methods:
                out.append('  ' + name + ' :: ' + show_type(ty))
                if default:
                    out += p.indent(p.decl(default, True), 2)
            out.append('')
        for i in self.instances:
            ctx = ', '.join(i.context + ' ' + v for v in tyvars(i.ty))
            if len(tyvars(i.ty)) > 1:
                ctx = '(' + ctx + ')'
            head = 'instance ' + (ctx + ' => ' if ctx else '') + i.cls + ' ' + \
                show_type(i.ty, 2)
            out.append(head + (' where' if i.methods else ''))
            p.instance = True
            for m in i.methods:
                out += p.indent(p.decl(m, True), 2)
            p.instance = False
            out.append('')
        for f in self.funs:
            out += p.decl(f, True) + ['']
        out += ['main :: IO ()', 'main = do'] if self.prints else \
            ['main :: IO ()', 'main = return ()']
        for e in self.prints:
            v = e.kids[0]
            out += p.indent(p.cat(e.data + ' ', p.expr(v, 11, v.ty == STRING and
                                                       e.data == 'putStrLn')), 2)
        body = '\n'.join(out) + '\n'
        exts = [x for x, used in (('ScopedTypeVariables', p.scoped or 'forall ' in body or
                                   ' :: ' in body),
                                  ('BangPatterns', '!' in body)) if used]
        head = '{-# LANGUAGE ' + ', '.join(exts) + ' #-}\n' if exts else ''
        return head + 'module Main where\n\n' + ''.join(
            'import ' + i + '\n' for i in self.imports) + ('\n' if self.imports else '') + body


def show_data(d):
    head = ' '.join((d.name,) + d.vars)
    cons = []
    for c in d.cons:
        bang = [i in c.strict for i in range(len(c.fields))]
        if c.labels:
            fs = [n + ' :: ' + ('!' if b else '') + show_type(f, 2 if b else 0)
                  for n, f, b in zip(c.labels, c.fields, bang)]
            cons.append(c.name + ' { ' + ', '.join(fs) + ' }')
        elif c.infix:
            a, b = [('!' if s else '') + show_type(f, 2) for f, s in zip(c.fields, bang)]
            cons.append(a + ' ' + c.name + ' ' + b)
        else:
            cons.append(' '.join([c.name] + [('!' if b else '') + show_type(f, 2)
                                             for f, b in zip(c.fields, bang)]))
    out = [('newtype ' if d.newtype else 'data ') + head + ' = ' + cons[0]]
    out += ['  | ' + c for c in cons[1:]]
    out[:0] = [c.infix for c in d.cons if c.infix]
    if d.derives:
        out.append('  deriving (' + ', '.join(d.derives) + ')')
    return out
