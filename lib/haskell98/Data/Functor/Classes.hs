-- Data.Functor.Classes (base): equality, ordering, showing and reading
-- lifted to unary and binary type constructors.  Read1 and Read2 have
-- base's ReadS methods (liftReadsPrec, liftReadList) and its ReadPrec ones
-- (liftReadPrec, liftReadListPrec), each defined from the other by
-- default, as in base.
module Data.Functor.Classes (
    Eq1(liftEq), eq1, Ord1(liftCompare), compare1,
    Show1(liftShowsPrec, liftShowList), showsPrec1,
    Read1(liftReadsPrec, liftReadList, liftReadPrec, liftReadListPrec),
    readsPrec1, readPrec1, liftReadListDefault, liftReadListPrecDefault,
    Eq2(liftEq2), eq2, Ord2(liftCompare2), compare2,
    Show2(liftShowsPrec2, liftShowList2), showsPrec2,
    Read2(liftReadsPrec2, liftReadList2, liftReadPrec2, liftReadListPrec2),
    readsPrec2, readPrec2, liftReadList2Default, liftReadListPrec2Default,
    readUnaryWith, readBinaryWith,
    readsData, readData, readsUnaryWith, readsUnary, readsUnary1,
    readsBinaryWith, readsBinary1,
    showsUnaryWith, showsUnary, showsUnary1, showsBinaryWith, showsBinary1
  ) where

import PreludeModern
import Data.Functor.Identity (Identity(Identity))
import Data.Functor.Const (Const(Const))
import Data.List.NonEmpty (NonEmpty((:|)))
import Text.ParserCombinators.ReadPrec (ReadPrec, readPrec_to_S, readS_to_Prec, prec, step, pfail)
import qualified Text.Read.Lex as L
import GHC.Read (Read(readPrec, readListPrec), list, expectP, parens)
import Complex (Complex((:+)))
import Data.Ord (Down(Down))
import Data.Proxy (Proxy(Proxy))

class Eq1 f where
  liftEq :: (a -> b -> Bool) -> f a -> f b -> Bool

eq1 :: (Eq1 f, Eq a) => f a -> f a -> Bool
eq1 = liftEq (==)

class Eq1 f => Ord1 f where
  liftCompare :: (a -> b -> Ordering) -> f a -> f b -> Ordering

compare1 :: (Ord1 f, Ord a) => f a -> f a -> Ordering
compare1 = liftCompare compare

class Show1 f where
  liftShowsPrec :: (Int -> a -> ShowS) -> ([a] -> ShowS) -> Int -> f a -> ShowS
  liftShowList :: (Int -> a -> ShowS) -> ([a] -> ShowS) -> [f a] -> ShowS
  liftShowList sp sl = showListWith (liftShowsPrec sp sl 0)

showsPrec1 :: (Show1 f, Show a) => Int -> f a -> ShowS
showsPrec1 = liftShowsPrec showsPrec showList

class Read1 f where
  liftReadsPrec :: (Int -> ReadS a) -> ReadS [a] -> Int -> ReadS (f a)
  liftReadsPrec rp rl = readPrec_to_S (liftReadPrec (readS_to_Prec rp) (readS_to_Prec (const rl)))
  liftReadList :: (Int -> ReadS a) -> ReadS [a] -> ReadS [f a]
  liftReadList rp rl = readListWith (liftReadsPrec rp rl 0)
  liftReadPrec :: ReadPrec a -> ReadPrec [a] -> ReadPrec (f a)
  liftReadPrec rp rl = readS_to_Prec (liftReadsPrec (readPrec_to_S rp) (readPrec_to_S rl 0))
  liftReadListPrec :: ReadPrec a -> ReadPrec [a] -> ReadPrec [f a]
  liftReadListPrec rp rl = readS_to_Prec (\_ -> liftReadList (readPrec_to_S rp) (readPrec_to_S rl 0))

readPrec1 :: (Read1 f, Read a) => ReadPrec (f a)
readPrec1 = liftReadPrec readPrec readListPrec

liftReadListDefault :: Read1 f => (Int -> ReadS a) -> ReadS [a] -> ReadS [f a]
liftReadListDefault rp rl = readPrec_to_S (liftReadListPrec (readS_to_Prec rp) (readS_to_Prec (const rl))) 0

liftReadListPrecDefault :: Read1 f => ReadPrec a -> ReadPrec [a] -> ReadPrec [f a]
liftReadListPrecDefault rp rl = list (liftReadPrec rp rl)

-- the reader of a constructor NAME with one argument, read by RP
readUnaryWith :: ReadPrec a -> String -> (a -> t) -> String -> ReadPrec t
readUnaryWith rp name cons kw = do
  expectP (L.Ident name)
  x <- step rp
  if name == kw then return (cons x) else pfail

readBinaryWith :: ReadPrec a -> ReadPrec b -> String -> (a -> b -> t) -> String -> ReadPrec t
readBinaryWith rp1 rp2 name cons kw = do
  expectP (L.Ident name)
  x <- step rp1
  y <- step rp2
  if name == kw then return (cons x y) else pfail

readsPrec1 :: (Read1 f, Read a) => Int -> ReadS (f a)
readsPrec1 = liftReadsPrec readsPrec readList

class Eq2 f where
  liftEq2 :: (a -> b -> Bool) -> (c -> d -> Bool) -> f a c -> f b d -> Bool

eq2 :: (Eq2 f, Eq a, Eq b) => f a b -> f a b -> Bool
eq2 = liftEq2 (==) (==)

class Eq2 f => Ord2 f where
  liftCompare2 :: (a -> b -> Ordering) -> (c -> d -> Ordering) -> f a c -> f b d -> Ordering

compare2 :: (Ord2 f, Ord a, Ord b) => f a b -> f a b -> Ordering
compare2 = liftCompare2 compare compare

class Show2 f where
  liftShowsPrec2 :: (Int -> a -> ShowS) -> ([a] -> ShowS) -> (Int -> b -> ShowS)
                 -> ([b] -> ShowS) -> Int -> f a b -> ShowS
  liftShowList2 :: (Int -> a -> ShowS) -> ([a] -> ShowS) -> (Int -> b -> ShowS)
                -> ([b] -> ShowS) -> [f a b] -> ShowS
  liftShowList2 sp1 sl1 sp2 sl2 = showListWith (liftShowsPrec2 sp1 sl1 sp2 sl2 0)

showsPrec2 :: (Show2 f, Show a, Show b) => Int -> f a b -> ShowS
showsPrec2 = liftShowsPrec2 showsPrec showList showsPrec showList

class Read2 f where
  liftReadsPrec2 :: (Int -> ReadS a) -> ReadS [a] -> (Int -> ReadS b) -> ReadS [b]
                 -> Int -> ReadS (f a b)
  liftReadsPrec2 rp1 rl1 rp2 rl2 =
    readPrec_to_S (liftReadPrec2 (readS_to_Prec rp1) (readS_to_Prec (const rl1))
                                 (readS_to_Prec rp2) (readS_to_Prec (const rl2)))
  liftReadList2 :: (Int -> ReadS a) -> ReadS [a] -> (Int -> ReadS b) -> ReadS [b]
                -> ReadS [f a b]
  liftReadList2 rp1 rl1 rp2 rl2 = readListWith (liftReadsPrec2 rp1 rl1 rp2 rl2 0)
  liftReadPrec2 :: ReadPrec a -> ReadPrec [a] -> ReadPrec b -> ReadPrec [b] -> ReadPrec (f a b)
  liftReadPrec2 rp1 rl1 rp2 rl2 =
    readS_to_Prec (liftReadsPrec2 (readPrec_to_S rp1) (readPrec_to_S rl1 0)
                                  (readPrec_to_S rp2) (readPrec_to_S rl2 0))
  liftReadListPrec2 :: ReadPrec a -> ReadPrec [a] -> ReadPrec b -> ReadPrec [b] -> ReadPrec [f a b]
  liftReadListPrec2 rp1 rl1 rp2 rl2 =
    readS_to_Prec (\_ -> liftReadList2 (readPrec_to_S rp1) (readPrec_to_S rl1 0)
                                       (readPrec_to_S rp2) (readPrec_to_S rl2 0))

readPrec2 :: (Read2 f, Read a, Read b) => ReadPrec (f a b)
readPrec2 = liftReadPrec2 readPrec readListPrec readPrec readListPrec

liftReadList2Default :: Read2 f => (Int -> ReadS a) -> ReadS [a] -> (Int -> ReadS b) -> ReadS [b] -> ReadS [f a b]
liftReadList2Default rp1 rl1 rp2 rl2 =
  readPrec_to_S (liftReadListPrec2 (readS_to_Prec rp1) (readS_to_Prec (const rl1))
                                   (readS_to_Prec rp2) (readS_to_Prec (const rl2))) 0

liftReadListPrec2Default :: Read2 f => ReadPrec a -> ReadPrec [a] -> ReadPrec b -> ReadPrec [b] -> ReadPrec [f a b]
liftReadListPrec2Default rp1 rl1 rp2 rl2 = list (liftReadPrec2 rp1 rl1 rp2 rl2)

readsPrec2 :: (Read2 f, Read a, Read b) => Int -> ReadS (f a b)
readsPrec2 = liftReadsPrec2 readsPrec readList readsPrec readList

-- the list syntax [x, y, ...], as the Prelude shows and reads lists
showListWith :: (a -> ShowS) -> [a] -> ShowS
showListWith _ [] s = "[]" ++ s
showListWith showx (x:xs) s = '[' : showx x (showl xs)
  where showl [] = ']' : s
        showl (y:ys) = ',' : showx y (showl ys)

readListWith :: ReadS a -> ReadS [a]
readListWith rx = readParen False (\r -> [pr | ("[", s) <- lex r, pr <- readl s])
  where readl s = [([], t) | ("]", t) <- lex s] ++
                  [(x : xs, u) | (x, t) <- rx s, (xs, u) <- readl' t]
        readl' s = [([], t) | ("]", t) <- lex s] ++
                   [(x : xs, v) | (",", t) <- lex s, (x, u) <- rx t, (xs, v) <- readl' u]

-- Building blocks for instances.

readsData :: (String -> ReadS a) -> Int -> ReadS a
readsData reader d = readParen (d > 10) (\r -> [res | (s, t) <- lex r, res <- reader s t])

readData :: (String -> ReadS a) -> Int -> ReadS a
readData = readsData

readsUnaryWith :: (Int -> ReadS a) -> String -> (a -> t) -> String -> ReadS t
readsUnaryWith rp name cons kw s = [(cons x, t) | kw == name, (x, t) <- rp 11 s]

readsUnary :: Read a => String -> (a -> t) -> String -> ReadS t
readsUnary = readsUnaryWith readsPrec

readsUnary1 :: (Read1 f, Read a) => String -> (f a -> t) -> String -> ReadS t
readsUnary1 = readsUnaryWith readsPrec1

readsBinaryWith :: (Int -> ReadS a) -> (Int -> ReadS b) -> String -> (a -> b -> t)
                -> String -> ReadS t
readsBinaryWith rp1 rp2 name cons kw s =
  [(cons x y, u) | kw == name, (x, t) <- rp1 11 s, (y, u) <- rp2 11 t]

readsBinary1 :: (Read1 f, Read1 g, Read a) => String -> (f a -> g a -> t) -> String -> ReadS t
readsBinary1 = readsBinaryWith readsPrec1 readsPrec1

showsUnaryWith :: (Int -> a -> ShowS) -> String -> Int -> a -> ShowS
showsUnaryWith sp name d x = showParen (d > 10) (showString name . showChar ' ' . sp 11 x)

showsUnary :: Show a => String -> Int -> a -> ShowS
showsUnary = showsUnaryWith showsPrec

showsUnary1 :: (Show1 f, Show a) => String -> Int -> f a -> ShowS
showsUnary1 = showsUnaryWith showsPrec1

showsBinaryWith :: (Int -> a -> ShowS) -> (Int -> b -> ShowS) -> String -> Int -> a -> b -> ShowS
showsBinaryWith sp1 sp2 name d x y =
  showParen (d > 10) (showString name . showChar ' ' . sp1 11 x . showChar ' ' . sp2 11 y)

showsBinary1 :: (Show1 f, Show1 g, Show a) => String -> Int -> f a -> g a -> ShowS
showsBinary1 = showsBinaryWith showsPrec1 showsPrec1

-- Instances.

instance Eq1 Maybe where
  liftEq _ Nothing Nothing = True
  liftEq eq (Just x) (Just y) = eq x y
  liftEq _ _ _ = False

instance Ord1 Maybe where
  liftCompare _ Nothing Nothing = EQ
  liftCompare _ Nothing (Just _) = LT
  liftCompare _ (Just _) Nothing = GT
  liftCompare cmp (Just x) (Just y) = cmp x y

instance Show1 Maybe where
  liftShowsPrec _ _ _ Nothing = showString "Nothing"
  liftShowsPrec sp _ d (Just x) = showsUnaryWith sp "Just" d x

instance Read1 Maybe where
  liftReadsPrec rp _ d =
    readParen False (\r -> [(Nothing, s) | ("Nothing", s) <- lex r]) `orElse`
    readsData (readsUnaryWith rp "Just" Just) d
    where orElse f g s = f s ++ g s

instance Eq1 [] where
  liftEq _ [] [] = True
  liftEq eq (x:xs) (y:ys) = eq x y && liftEq eq xs ys
  liftEq _ _ _ = False

instance Ord1 [] where
  liftCompare _ [] [] = EQ
  liftCompare _ [] (_:_) = LT
  liftCompare _ (_:_) [] = GT
  liftCompare cmp (x:xs) (y:ys) = cmp x y <> liftCompare cmp xs ys

instance Show1 [] where
  liftShowsPrec _ sl _ = sl

instance Read1 [] where
  liftReadsPrec _ rl _ = rl

instance Eq1 NonEmpty where
  liftEq eq (a :| as) (b :| bs) = eq a b && liftEq eq as bs

instance Ord1 NonEmpty where
  liftCompare cmp (a :| as) (b :| bs) = cmp a b <> liftCompare cmp as bs

instance Show1 NonEmpty where
  liftShowsPrec sp sl d (a :| as) =
    showParen (d > 5) (sp 6 a . showString " :| " . liftShowsPrec sp sl 6 as)

instance Read1 NonEmpty where
  liftReadsPrec rp rl d = readParen (d > 5) (\s ->
    [(a :| as, u) | (a, t) <- rp 6 s, (":|", t') <- lex t, (as, u) <- rl t'])

instance Eq1 Identity where
  liftEq eq (Identity x) (Identity y) = eq x y

instance Ord1 Identity where
  liftCompare cmp (Identity x) (Identity y) = cmp x y

instance Show1 Identity where
  liftShowsPrec sp _ d (Identity x) = showsUnaryWith sp "Identity" d x

instance Read1 Identity where
  liftReadsPrec rp _ = readsData (readsUnaryWith rp "Identity" Identity)

instance Eq a => Eq1 (Either a) where
  liftEq = liftEq2 (==)

instance Ord a => Ord1 (Either a) where
  liftCompare = liftCompare2 compare

instance Show a => Show1 (Either a) where
  liftShowsPrec = liftShowsPrec2 showsPrec showList

instance Read a => Read1 (Either a) where
  liftReadsPrec = liftReadsPrec2 readsPrec readList

instance Eq a => Eq1 ((,) a) where
  liftEq = liftEq2 (==)

instance Ord a => Ord1 ((,) a) where
  liftCompare = liftCompare2 compare

instance Show a => Show1 ((,) a) where
  liftShowsPrec = liftShowsPrec2 showsPrec showList

instance Read a => Read1 ((,) a) where
  liftReadsPrec = liftReadsPrec2 readsPrec readList

instance Eq a => Eq1 (Const a) where
  liftEq = liftEq2 (==)

instance Ord a => Ord1 (Const a) where
  liftCompare = liftCompare2 compare

instance Show a => Show1 (Const a) where
  liftShowsPrec = liftShowsPrec2 showsPrec showList

instance Eq2 Either where
  liftEq2 e1 _ (Left x) (Left y) = e1 x y
  liftEq2 _ e2 (Right x) (Right y) = e2 x y
  liftEq2 _ _ _ _ = False

instance Ord2 Either where
  liftCompare2 c1 _ (Left x) (Left y) = c1 x y
  liftCompare2 _ _ (Left _) (Right _) = LT
  liftCompare2 _ _ (Right _) (Left _) = GT
  liftCompare2 _ c2 (Right x) (Right y) = c2 x y

instance Show2 Either where
  liftShowsPrec2 sp1 _ _ _ d (Left x) = showsUnaryWith sp1 "Left" d x
  liftShowsPrec2 _ _ sp2 _ d (Right x) = showsUnaryWith sp2 "Right" d x

instance Read2 Either where
  liftReadsPrec2 rp1 _ rp2 _ d s =
    readsData (readsUnaryWith rp1 "Left" Left) d s ++
    readsData (readsUnaryWith rp2 "Right" Right) d s

instance Eq2 (,) where
  liftEq2 e1 e2 (x1, y1) (x2, y2) = e1 x1 x2 && e2 y1 y2

instance Ord2 (,) where
  liftCompare2 c1 c2 (x1, y1) (x2, y2) = c1 x1 x2 <> c2 y1 y2

instance Show2 (,) where
  liftShowsPrec2 sp1 _ sp2 _ _ (x, y) =
    showChar '(' . sp1 0 x . showChar ',' . sp2 0 y . showChar ')'

instance Read2 (,) where
  liftReadsPrec2 rp1 _ rp2 _ _ = readParen False (\r ->
    [((x, y), w) | ("(", s) <- lex r, (x, t) <- rp1 0 s, (",", u) <- lex t,
                   (y, v) <- rp2 0 u, (")", w) <- lex v])

instance Eq2 Const where
  liftEq2 eq _ (Const x) (Const y) = eq x y

instance Ord2 Const where
  liftCompare2 cmp _ (Const x) (Const y) = cmp x y

instance Show2 Const where
  liftShowsPrec2 sp _ _ _ d (Const x) = showsUnaryWith sp "Const" d x

instance Read2 Const where
  liftReadsPrec2 rp _ _ _ = readsData (readsUnaryWith rp "Const" Const)

instance Read a => Read1 (Const a) where
  liftReadsPrec = liftReadsPrec2 readsPrec readList

instance Eq1 Down where
  liftEq eq (Down x) (Down y) = eq x y

instance Ord1 Down where
  liftCompare cmp (Down x) (Down y) = case cmp x y of
    LT -> GT
    EQ -> EQ
    GT -> LT

instance Show1 Down where
  liftShowsPrec sp _ d (Down x) = showsUnaryWith sp "Down" d x

instance Read1 Down where
  liftReadsPrec rp _ = readsData (readsUnaryWith rp "Down" Down)

instance Eq1 Proxy where
  liftEq _ _ _ = True

instance Ord1 Proxy where
  liftCompare _ _ _ = EQ

instance Show1 Proxy where
  liftShowsPrec _ _ _ _ = showString "Proxy"

instance Read1 Proxy where
  liftReadsPrec _ _ _ = readParen False (\r -> [(Proxy, s) | ("Proxy", s) <- lex r])

instance Eq1 Complex where
  liftEq eq (x :+ y) (u :+ v) = eq x u && eq y v

instance Show1 Complex where
  liftShowsPrec sp _ d (x :+ y) =
    showParen (d > 6) (sp 7 x . showString " :+ " . sp 7 y)

instance Read1 Complex where
  liftReadsPrec rp _ d = readParen (d > 6) (\s ->
    [(x :+ y, u) | (x, t) <- rp 7 s, (":+", t') <- lex t, (y, u) <- rp 7 t'])

instance Eq a => Eq2 ((,,) a) where
  liftEq2 e1 e2 (u1, x1, y1) (v1, x2, y2) = u1 == v1 && e1 x1 x2 && e2 y1 y2

instance Ord a => Ord2 ((,,) a) where
  liftCompare2 c1 c2 (u1, x1, y1) (v1, x2, y2) = compare u1 v1 <> c1 x1 x2 <> c2 y1 y2

instance Show a => Show2 ((,,) a) where
  liftShowsPrec2 sp1 _ sp2 _ _ (x, y, z) =
    showTuple [showsPrec 0 x, sp1 0 y, sp2 0 z]

instance Read a => Read2 ((,,) a) where
  liftReadsPrec2 rp1 _ rp2 _ _ = readParen False (\r ->
    [((a, x, y), w) | ("(", r1) <- lex r, (a, r2) <- readsPrec 0 r1, (",", r3) <- lex r2,
                      (x, r4) <- rp1 0 r3, (",", r5) <- lex r4,
                      (y, r6) <- rp2 0 r5, (")", w) <- lex r6])

instance (Eq a, Eq b) => Eq2 ((,,,) a b) where
  liftEq2 e1 e2 (u1, u2, x1, y1) (v1, v2, x2, y2) =
    u1 == v1 && u2 == v2 && e1 x1 x2 && e2 y1 y2

instance (Ord a, Ord b) => Ord2 ((,,,) a b) where
  liftCompare2 c1 c2 (u1, u2, x1, y1) (v1, v2, x2, y2) =
    compare u1 v1 <> compare u2 v2 <> c1 x1 x2 <> c2 y1 y2

instance (Show a, Show b) => Show2 ((,,,) a b) where
  liftShowsPrec2 sp1 _ sp2 _ _ (x, y, z, w) =
    showTuple [showsPrec 0 x, showsPrec 0 y, sp1 0 z, sp2 0 w]

instance (Read a, Read b) => Read2 ((,,,) a b) where
  liftReadsPrec2 rp1 _ rp2 _ _ = readParen False (\r ->
    [((a, b, x, y), w) | ("(", r1) <- lex r, (a, r2) <- readsPrec 0 r1, (",", r3) <- lex r2,
                         (b, r4) <- readsPrec 0 r3, (",", r5) <- lex r4,
                         (x, r6) <- rp1 0 r5, (",", r7) <- lex r6,
                         (y, r8) <- rp2 0 r7, (")", w) <- lex r8])

showTuple :: [ShowS] -> ShowS
showTuple ss = showChar '(' . go ss
  where go [s] = s . showChar ')'
        go (s : r) = s . showChar ',' . go r

instance (Eq a, Eq b) => Eq1 ((,,) a b) where
  liftEq = liftEq2 (==)

instance (Ord a, Ord b) => Ord1 ((,,) a b) where
  liftCompare = liftCompare2 compare

instance (Show a, Show b) => Show1 ((,,) a b) where
  liftShowsPrec = liftShowsPrec2 showsPrec showList

instance (Read a, Read b) => Read1 ((,,) a b) where
  liftReadsPrec = liftReadsPrec2 readsPrec readList

instance (Eq a, Eq b, Eq c) => Eq1 ((,,,) a b c) where
  liftEq = liftEq2 (==)

instance (Ord a, Ord b, Ord c) => Ord1 ((,,,) a b c) where
  liftCompare = liftCompare2 compare

instance (Show a, Show b, Show c) => Show1 ((,,,) a b c) where
  liftShowsPrec = liftShowsPrec2 showsPrec showList

instance (Read a, Read b, Read c) => Read1 ((,,,) a b c) where
  liftReadsPrec = liftReadsPrec2 readsPrec readList
