{-# LANGUAGE FunctionalDependencies, AllowAmbiguousTypes #-}
-- PreludeModern: the names GHC's base Prelude exports beyond the Haskell
-- 2010 Prelude, for yale-haskell --modern-prelude (which imports this
-- module implicitly, next to the Prelude; doc/plans/MICROCABAL.md step 2).
--
-- Differences from base, still to do (plan step 2b):
--   * Monad has no Applicative superclass: a type needs Functor,
--     Applicative and Monad instances given separately, and a Monad
--     instance must define return (base defaults it to pure).
--   * fail is MonadFail's (the Prelude's Monad fail is hidden), but a
--     refutable pattern in do still calls the Haskell 98 Monad fail.
--   * Foldable and Traversable replace the Prelude's list functions
--     (length, elem, sum, mapM_, mapM, ...) in user modules: the implicit
--     Prelude import leaves them out (prelude-symbol-entry,
--     src/compiler/top/symbol-table.mumble).  toList, foldl' and foldr'
--     are Data.Foldable's, not the Prelude's (*not-in-ghc-prelude*).
module PreludeModern (
    Applicative(pure, (<*>), (*>), (<*), liftA2), Alternative(empty, (<|>), some, many),
    MonadFail(fail), (<$>), (<$), (<**>), liftA, liftA3, optional,
    Semigroup((<>), sconcat, stimes), Monoid(mempty, mappend, mconcat),
    NonEmpty((:|)),
    Foldable(fold, foldMap, foldMap', foldr, foldl, foldr', foldl', foldr1, foldl1, toList,
             null, length, elem, maximum, minimum, sum, product),
    Traversable(traverse, sequenceA, mapM, sequence),
    mapM_, sequence_, concat, concatMap, and, or, any, all, notElem,
    find, maximumBy, minimumBy, WrappedMonad(WrapMonad, unwrapMonad),
    IP(ip), TypeEquality, QuantifiedConstraint, ConstraintApply, Type,
    CallStack(EmptyCallStack, PushCallStack, FreezeCallStack),
    SrcLoc(SrcLoc, srcLocPackage, srcLocModule, srcLocFile, srcLocStartLine,
           srcLocStartCol, srcLocEndLine, srcLocEndCol),
    callStackText, callSiteText,
    Word,
    errorWithoutStackTrace
  ) where

import Data.Word (Word)   -- GHC's Prelude exports Word
import Data.Bits (Bits((.&.), (.|.), xor, complement, zeroBits), oneBits,
                  And(And), Ior(Ior), Xor(Xor), Iff(Iff))

import PreludeIO (catch)
import Monad (MonadPlus(mzero, mplus))
import PreludeCore (Functor((<$)))
import Complex (Complex((:+)))
import Array (Array, Ix, elems, bounds, listArray)
import PreludeArray (arrayElems, arrayLength)
import Prelude hiding (foldr, foldl, foldr1, foldl1, null, length, elem,
                       maximum, minimum, sum, product, mapM, sequence,
                       mapM_, sequence_, concat, concatMap, and, or, any,
                       all, notElem)
import qualified Prelude as L

infixl 4 <*>, <*, *>, <**>, <$>
infixl 3 <|>
infixr 6 <>

-- As base: an instance defines pure and (<*>) or liftA2.
class Functor f => Applicative f where
  pure   :: a -> f a
  (<*>)  :: f (a -> b) -> f a -> f b
  (*>)   :: f a -> f b -> f b
  (<*)   :: f a -> f b -> f a
  liftA2 :: (a -> b -> c) -> f a -> f b -> f c

  f <*> a = liftA2 id f a
  a *> b = (id <$ a) <*> b
  a <* b = liftA2 const a b
  liftA2 f a b = fmap f a <*> b

liftA :: Applicative f => (a -> b) -> f a -> f b
liftA f a = pure f <*> a

liftA3 :: Applicative f => (a -> b -> c -> d) -> f a -> f b -> f c -> f d
liftA3 f a b c = fmap f a <*> b <*> c

(<$>) :: Functor f => (a -> b) -> f a -> f b
(<$>) = fmap


(<**>) :: Applicative f => f a -> f (a -> b) -> f b
(<**>) = liftA2 (\a f -> f a)

{-# liftA :: Inline #-}
{-# liftA2 :: Inline #-}
{-# liftA3 :: Inline #-}
{-# (<$>) :: Inline #-}

class Applicative f => Alternative f where
  empty :: f a
  (<|>) :: f a -> f a -> f a
  some  :: f a -> f [a]
  many  :: f a -> f [a]

  some v = (:) <$> v <*> many v
  many v = some v <|> pure []

optional :: Alternative f => f a -> f (Maybe a)
optional v = Just <$> v <|> pure Nothing

class Monad m => MonadFail m where
  fail :: String -> m a

-- Instances for the Prelude's types

instance Applicative Maybe where
  pure = Just
  Just f <*> m = fmap f m
  Nothing <*> _ = Nothing
  -- (its own liftA2: the class default goes through fmap and <*>,
  -- bench/modern/foldable's traverse in Maybe)
  liftA2 f (Just a) (Just b) = Just (f a b)
  liftA2 _ _ _ = Nothing
  {-# pure :: Inline #-}
  {-# (<*>) :: Inline #-}
  {-# liftA2 :: Inline #-}

instance Alternative Maybe where
  empty = Nothing
  Nothing <|> r = r
  l       <|> _ = l

instance MonadFail Maybe where
  fail _ = Nothing

instance Applicative [] where
  pure x = [x]
  fs <*> xs = [f x | f <- fs, x <- xs]
  liftA2 f xs ys = [f x y | x <- xs, y <- ys]

instance Alternative [] where
  empty = []
  (<|>) = (++)

instance MonadFail [] where
  fail _ = []

instance Applicative IO where
  pure = return
  f <*> a = f >>= \g -> a >>= \x -> return (g x)
  liftA2 f a b = a >>= \x -> b >>= \y -> return (f x y)
  a *> b = a >> b

instance Alternative IO where
  empty = ioError (userError "mzero")
  a <|> b = a `catch` \_ -> b

instance MonadFail IO where
  fail s = ioError (userError s)

instance Functor (Either e) where
  fmap _ (Left e)  = Left e
  fmap f (Right a) = Right (f a)

instance Applicative (Either e) where
  pure = Right
  Left e  <*> _ = Left e
  Right f <*> r = fmap f r
  liftA2 _ (Left e) _ = Left e
  liftA2 f (Right a) r = fmap (f a) r

instance Monad (Either e) where
  return = Right
  Left e  >>= _ = Left e
  Right a >>= k = k a

-- Functions (the reader monad), as in base.
instance Functor ((->) r) where
  fmap = (.)

instance Applicative ((->) r) where
  pure = const
  f <*> g = \x -> f x (g x)

instance Monad ((->) r) where
  return = const
  f >>= k = \x -> k (f x) x

instance Semigroup b => Semigroup (a -> b) where
  f <> g = \x -> f x <> g x

instance Monoid b => Monoid (a -> b) where
  mempty = \_ -> mempty

-- IO, as in base: the actions in order, their results combined.
instance Semigroup a => Semigroup (IO a) where
  m <> n = m >>= \a -> n >>= \b -> return (a <> b)

instance Monoid a => Monoid (IO a) where
  mempty = return mempty

class Semigroup a where
  (<>) :: a -> a -> a
  sconcat :: NonEmpty a -> a
  stimes :: Integral b => b -> a -> a

  sconcat (a :| as) = go a as
    where go b (c : cs) = b <> go c cs
          go b [] = b
  stimes n x
    | n <= 0 = error "stimes: positive multiplier expected"
    | n == 1 = x
    | even n = let y = stimes (n `div` 2) x in y <> y
    | otherwise = x <> stimes (n - 1) x

-- Data.List.NonEmpty's type, here for sconcat (base: GHC.Base); not
-- exported by the implicit import (*not-in-ghc-prelude*).
infixr 5 :|
data NonEmpty a = a :| [a] deriving (Eq, Ord, Show, Read)

neList :: NonEmpty a -> [a]
neList (x :| xs) = x : xs

neFromList :: [a] -> NonEmpty a
neFromList (x : xs) = x :| xs
neFromList [] = error "NonEmpty.fromList: empty list"

instance Functor NonEmpty where
  fmap f (x :| xs) = f x :| L.map f xs

instance Foldable NonEmpty where
  foldr f z (x :| xs) = f x (L.foldr f z xs)
  null _ = False

instance Traversable NonEmpty where
  traverse f (x :| xs) = liftA2 (:|) (f x) (traverse f xs)

instance Applicative NonEmpty where
  pure x = x :| []
  fs <*> xs = neFromList [f x | f <- neList fs, x <- neList xs]

instance Monad NonEmpty where
  return x = x :| []
  m >>= f = neFromList (L.concatMap (neList . f) (neList m))

instance Semigroup (NonEmpty a) where
  (x :| xs) <> (y :| ys) = x :| (xs ++ y : ys)

class Semigroup a => Monoid a where
  mempty  :: a
  mappend :: a -> a -> a
  mconcat :: [a] -> a

  mappend = (<>)
  mconcat = L.foldr mappend mempty

instance Semigroup [a] where
  (<>) = (++)

instance Monoid [a] where
  mempty = []

instance Semigroup Ordering where
  LT <> _ = LT
  EQ <> y = y
  GT <> _ = GT

instance Monoid Ordering where
  mempty = EQ

instance Semigroup () where
  _ <> _ = ()

instance Monoid () where
  mempty = ()

instance Semigroup a => Semigroup (Maybe a) where
  Nothing <> b       = b
  a       <> Nothing = a
  Just a  <> Just b  = Just (a <> b)

instance Semigroup a => Monoid (Maybe a) where
  mempty = Nothing

instance Semigroup (Either a b) where
  Left _ <> b = b
  a      <> _ = a

instance (Semigroup a, Semigroup b) => Semigroup (a, b) where
  (a, b) <> (a', b') = (a <> a', b <> b')

instance (Monoid a, Monoid b) => Monoid (a, b) where
  mempty = (mempty, mempty)

instance (Semigroup a, Semigroup b, Semigroup c) => Semigroup (a, b, c) where
  (a, b, c) <> (a', b', c') = (a <> a', b <> b', c <> c')

instance (Monoid a, Monoid b, Monoid c) => Monoid (a, b, c) where
  mempty = (mempty, mempty, mempty)

instance (Semigroup a, Semigroup b, Semigroup c, Semigroup d) => Semigroup (a, b, c, d) where
  (a, b, c, d) <> (a', b', c', d') = (a <> a', b <> b', c <> c', d <> d')

instance (Monoid a, Monoid b, Monoid c, Monoid d) => Monoid (a, b, c, d) where
  mempty = (mempty, mempty, mempty, mempty)

instance (Semigroup a, Semigroup b, Semigroup c, Semigroup d, Semigroup e)
    => Semigroup (a, b, c, d, e) where
  (a, b, c, d, e) <> (a', b', c', d', e') = (a <> a', b <> b', c <> c', d <> d', e <> e')

instance (Monoid a, Monoid b, Monoid c, Monoid d, Monoid e) => Monoid (a, b, c, d, e) where
  mempty = (mempty, mempty, mempty, mempty, mempty)

-- Data.Bits' monoids (base 4.16)
instance Bits a => Semigroup (And a) where
  And x <> And y = And (x .&. y)

instance Bits a => Monoid (And a) where
  mempty = And oneBits

instance Bits a => Semigroup (Ior a) where
  Ior x <> Ior y = Ior (x .|. y)

instance Bits a => Monoid (Ior a) where
  mempty = Ior zeroBits

instance Bits a => Semigroup (Xor a) where
  Xor x <> Xor y = Xor (x `xor` y)

instance Bits a => Monoid (Xor a) where
  mempty = Xor zeroBits

instance Bits a => Semigroup (Iff a) where
  Iff x <> Iff y = Iff (complement (x `xor` y))

instance Bits a => Monoid (Iff a) where
  mempty = Iff oneBits

instance Functor ((,) a) where
  fmap f (x, y) = (x, f y)

instance Monoid a => Applicative ((,) a) where
  pure x = (mempty, x)
  (u, f) <*> (v, x) = (u <> v, f x)

instance Monoid a => Monad ((,) a) where
  (u, a) >>= k = case k a of (v, b) -> (u <> v, b)

instance Functor ((,,) a b) where
  fmap f (a, b, x) = (a, b, f x)

instance (Monoid a, Monoid b) => Applicative ((,,) a b) where
  pure x = (mempty, mempty, x)
  (a, b, f) <*> (a', b', x) = (a <> a', b <> b', f x)

instance (Monoid a, Monoid b) => Monad ((,,) a b) where
  (u, v, a) >>= k = case k a of (u', v', b) -> (u <> u', v <> v', b)

instance Functor ((,,,) a b c) where
  fmap f (a, b, c, x) = (a, b, c, f x)

instance (Monoid a, Monoid b, Monoid c) => Applicative ((,,,) a b c) where
  pure x = (mempty, mempty, mempty, x)
  (a, b, c, f) <*> (a', b', c', x) = (a <> a', b <> b', c <> c', f x)

instance (Monoid a, Monoid b, Monoid c) => Monad ((,,,) a b c) where
  (u, v, w, a) >>= k = case k a of (u', v', w', b) -> (u <> u', v <> v', w <> w', b)

-- Foldable and Traversable (base's Data.Foldable, Data.Traversable)

infix 4 `elem`, `notElem`

class Foldable t where
  fold    :: Monoid m => t m -> m
  foldMap :: Monoid m => (a -> m) -> t a -> m
  foldMap' :: Monoid m => (a -> m) -> t a -> m
  foldr   :: (a -> b -> b) -> b -> t a -> b
  foldl   :: (b -> a -> b) -> b -> t a -> b
  foldr'  :: (a -> b -> b) -> b -> t a -> b
  foldl'  :: (b -> a -> b) -> b -> t a -> b
  foldr1  :: (a -> a -> a) -> t a -> a
  foldl1  :: (a -> a -> a) -> t a -> a
  toList  :: t a -> [a]
  null    :: t a -> Bool
  length  :: t a -> Int
  elem    :: Eq a => a -> t a -> Bool
  maximum :: Ord a => t a -> a
  minimum :: Ord a => t a -> a
  sum     :: Num a => t a -> a
  product :: Num a => t a -> a

  -- foldMap or foldr is defined; the rest go through the list
  fold = foldMap id
  foldMap f = foldr (\x m -> f x `mappend` m) mempty
  foldMap' f = foldl' (\acc a -> acc `mappend` f a) mempty
  foldr f z t = appEndoF (foldMap (\x -> EndoF (f x)) t) z
  foldl f z t = L.foldl f z (toList t)
  foldr' f z t = L.foldr f z (toList t)
  foldl' f z t = strictFoldl f z (toList t)
  foldr1 f t = L.foldr1 f (nonEmpty "foldr1" t)
  foldl1 f t = L.foldl1 f (nonEmpty "foldl1" t)
  toList t = foldr (:) [] t
  null t = L.null (toList t)
  length t = strictFoldl (\n _ -> n + 1) 0 (toList t)
  elem x t = L.elem x (toList t)
  maximum t = L.maximum (nonEmpty "maximum" t)
  minimum t = L.minimum (nonEmpty "minimum" t)
  sum t = strictFoldl (+) 0 (toList t)
  product t = strictFoldl (*) 1 (toList t)

newtype EndoF b = EndoF (b -> b)

appEndoF :: EndoF b -> b -> b
appEndoF (EndoF f) = f

instance Semigroup (EndoF b) where
  EndoF f <> EndoF g = EndoF (\x -> f (g x))

instance Monoid (EndoF b) where
  mempty = EndoF (\x -> x)

strictFoldl :: (b -> a -> b) -> b -> [a] -> b
strictFoldl f z []     = z
strictFoldl f z (x:xs) = let z' = f z x in z' `seq` strictFoldl f z' xs

instance Foldable [] where
  -- eta-expanded, so that each is a known function of its arity
  foldMap f xs  = mconcat (L.map f xs)
  foldr f z xs  = L.foldr f z xs
  foldl f z xs  = L.foldl f z xs
  foldl' f z xs = strictFoldl f z xs
  foldr1 f xs   = L.foldr1 f xs
  foldl1 f xs   = L.foldl1 f xs
  toList xs     = xs
  null xs       = L.null xs
  length xs     = L.length xs
  elem x xs     = L.elem x xs
  maximum xs    = L.maximum xs
  minimum xs    = L.minimum xs
  sum xs        = L.sum xs
  product xs    = L.product xs
  {-# foldr :: Inline #-}
  {-# foldl :: Inline #-}
  {-# foldl' :: Inline #-}
  {-# null :: Inline #-}
  {-# length :: Inline #-}
  {-# elem :: Inline #-}
  {-# maximum :: Inline #-}
  {-# minimum :: Inline #-}
  {-# sum :: Inline #-}
  {-# product :: Inline #-}

instance Foldable Maybe where
  foldr _ z Nothing  = z
  foldr f z (Just x) = f x z
  foldMap _ Nothing  = mempty
  foldMap f (Just x) = f x
  toList Nothing  = []
  toList (Just x) = [x]
  null Nothing = True
  null _       = False
  length Nothing = 0
  length _       = 1

instance Foldable (Either a) where
  foldr _ z (Left _)  = z
  foldr f z (Right y) = f y z
  foldMap _ (Left _)  = mempty
  foldMap f (Right y) = f y
  null (Left _) = True
  null _        = False
  length (Left _) = 0
  length _        = 1

instance Foldable ((,) a) where
  foldr f z (_, y) = f y z
  foldMap f (_, y) = f y
  null _   = False
  length _ = 1

-- Monad has no Applicative superclass here, so mapM goes through this
-- Applicative for any Monad (Control.Applicative's).
-- ImplicitParams: ?x :: t is IP "x" t, ?x is ip @"x", and let ?x = e
-- gives the constraint to its body (src/compiler/type/
-- expression-typechecking.mumble's ip-let).  GHC.Classes' class.
class IP x a | x -> a where
  ip :: a

-- HasCallStack (GHC.Stack) is the implicit parameter ?callStack, and where
-- a function that has it is used, the compiler gives it pushCallSite SITE
-- STACK: SITE the lines of the function's name, the file, the line and
-- column where the use begins and those where it ends, and the module;
-- STACK the enclosing function's ?callStack, or EmptyCallStack
-- (src/compiler/type/call-stacks.mumble).
data CallStack
  = EmptyCallStack
  | PushCallStack [Char] SrcLoc CallStack
  | FreezeCallStack CallStack

data SrcLoc = SrcLoc
  { srcLocPackage   :: [Char]
  , srcLocModule    :: [Char]
  , srcLocFile      :: [Char]
  , srcLocStartLine :: Int
  , srcLocStartCol  :: Int
  , srcLocEndLine   :: Int
  , srcLocEndCol    :: Int
  } deriving (Eq, Show)

pushCallSite :: [Char] -> CallStack -> CallStack
pushCallSite _ s@(FreezeCallStack _) = s
pushCallSite site s = PushCallStack (field 0) loc s
  where
    fields  = lines site
    field n = fields !! n
    num n   = digits 0 (field n)
    digits n []       = n
    digits n (c : cs) = digits (10 * n + (fromEnum c - 48)) cs
    loc = SrcLoc "main" (field 6) (field 1) (num 2) (num 3) (num 4) (num 5)

-- GHC.Stack's prettyCallStack: nothing for an empty stack.
callStackText :: CallStack -> [Char]
callStackText s = case callSites s of
  [] -> ""
  cs -> "CallStack (from HasCallStack):" ++ L.concatMap (("\n  " ++) . callSiteText) cs

callSites :: CallStack -> [([Char], SrcLoc)]
callSites EmptyCallStack         = []
callSites (PushCallStack f l s)  = (f, l) : callSites s
callSites (FreezeCallStack s)    = callSites s

callSiteText :: ([Char], SrcLoc) -> [Char]
callSiteText (f, SrcLoc p m file l c _ _) =
  f ++ ", called at " ++ file ++ ":" ++ show l ++ ":" ++ show c ++ " in " ++ p ++ ":" ++ m

-- The kind of types, * too (Data.Kind exports it).
data Type

-- A given equality on a type family's application (SubstArg a ~ a, F a
-- ~ Int), kept as this class's constraint: wanted, its types are unified
-- and its dictionary is (); given, the application reduces to the other
-- type (src/compiler/type/mp-classes.mumble's given-family-reduction).
class TypeEquality a b

-- QuantifiedConstraints: forall x. C x => D (t x) is this class's
-- constraint on that polytype, whose dictionary is a function from the
-- premises' dictionaries to the head's (src/compiler/type/mp-classes
-- .mumble's quantified constraints).
class QuantifiedConstraint q

-- ConstraintKinds: an assertion whose class is a type variable (c y,
-- f (g x)) is this class's constraint on that application, resolved as
-- the class's once the variable is one (src/compiler/type/mp-classes
-- .mumble's process-capp-placeholder); given, it is matched as written.
class ConstraintApply c

newtype WrappedMonad m a = WrapMonad { unwrapMonad :: m a }

instance Monad m => Functor (WrappedMonad m) where
  fmap f (WrapMonad m) = WrapMonad (m >>= \x -> return (f x))

instance Monad m => Applicative (WrappedMonad m) where
  pure x = WrapMonad (return x)
  WrapMonad f <*> WrapMonad a = WrapMonad (f >>= \g -> a >>= \x -> return (g x))

instance Monad m => Monad (WrappedMonad m) where
  a >>= f = WrapMonad (unwrapMonad a >>= \x -> unwrapMonad (f x))

-- MonadPlus has no Alternative superclass here either: Alternative m
-- from MonadPlus m comes through this (type-utils.mumble's
-- monad-implied-class?)
instance MonadPlus m => Alternative (WrappedMonad m) where
  empty = WrapMonad mzero
  WrapMonad a <|> WrapMonad b = WrapMonad (mplus a b)

class (Functor t, Foldable t) => Traversable t where
  traverse  :: Applicative f => (a -> f b) -> t a -> f (t b)
  sequenceA :: Applicative f => t (f a) -> f (t a)
  mapM      :: Monad m => (a -> m b) -> t a -> m (t b)
  sequence  :: Monad m => t (m a) -> m (t a)

  traverse f t = sequenceA (fmap f t)
  sequenceA t = traverse (\x -> x) t
  mapM f t = unwrapMonad (traverse (\x -> WrapMonad (f x)) t)
  sequence t = mapM (\x -> x) t

instance Traversable [] where
  traverse f xs = L.foldr (\x ys -> liftA2 (:) (f x) ys) (pure []) xs
  mapM f xs   = L.mapM f xs
  sequence xs = L.sequence xs

instance Traversable Maybe where
  traverse _ Nothing  = pure Nothing
  traverse f (Just x) = fmap Just (f x)

instance Traversable (Either a) where
  traverse _ (Left e)  = pure (Left e)
  traverse f (Right y) = fmap Right (f y)

instance Traversable ((,) a) where
  traverse f (x, y) = fmap (\y' -> (x, y')) (f y)

-- The Prelude's list functions over any Foldable
-- (inlined, so that at a known type they become the list functions)
{-# mapM_ :: Inline #-}
{-# sequence_ :: Inline #-}
{-# concat :: Inline #-}
{-# concatMap :: Inline #-}
{-# and :: Inline #-}
{-# or :: Inline #-}
{-# any :: Inline #-}
{-# all :: Inline #-}
{-# notElem :: Inline #-}

mapM_ :: (Foldable t, Monad m) => (a -> m b) -> t a -> m ()
mapM_ f t = foldr (\x k -> f x >> k) (return ()) t

sequence_ :: (Foldable t, Monad m) => t (m a) -> m ()
sequence_ t = foldr (\m k -> m >> k) (return ()) t

concat :: Foldable t => t [a] -> [a]
concat t = foldr (++) [] t

concatMap :: Foldable t => (a -> [b]) -> t a -> [b]
concatMap f t = foldr (\x ys -> f x ++ ys) [] t

and :: Foldable t => t Bool -> Bool
and t = L.and (toList t)

or :: Foldable t => t Bool -> Bool
or t = L.or (toList t)

any :: Foldable t => (a -> Bool) -> t a -> Bool
any p t = L.any p (toList t)

all :: Foldable t => (a -> Bool) -> t a -> Bool
all p t = L.all p (toList t)

notElem :: (Foldable t, Eq a) => a -> t a -> Bool
notElem x t = not (elem x t)

-- Data.Foldable's, not the Prelude's (*not-in-ghc-prelude*)

find :: Foldable t => (a -> Bool) -> t a -> Maybe a
find p t = case L.filter p (toList t) of
             (x:_) -> Just x
             []    -> Nothing

-- a structure's elements, of which the function named needs one
nonEmpty :: Foldable t => String -> t a -> [a]
nonEmpty f t = case toList t of
                 [] -> error (f ++ ": empty structure")
                 xs -> xs

maximumBy :: Foldable t => (a -> a -> Ordering) -> t a -> a
maximumBy cmp t = L.foldl1 (\x y -> case cmp x y of { GT -> x; _ -> y }) (nonEmpty "maximumBy" t)

minimumBy :: Foldable t => (a -> a -> Ordering) -> t a -> a
minimumBy cmp t = L.foldl1 (\x y -> case cmp x y of { GT -> y; _ -> x }) (nonEmpty "minimumBy" t)

-- base's instances for Complex (Data.Complex)
instance Functor Complex where
  fmap f (a :+ b) = f a :+ f b

instance Applicative Complex where
  pure a = a :+ a
  (f :+ g) <*> (a :+ b) = f a :+ g b

instance Monad Complex where
  return = pure
  (a :+ b) >>= f = realPartC (f a) :+ imagPartC (f b)
    where realPartC (x :+ _) = x
          imagPartC (_ :+ y) = y

instance Foldable Complex where
  foldr f z (a :+ b) = f a (f b z)

instance Traversable Complex where
  traverse f (a :+ b) = liftA2 (:+) (f a) (f b)

-- base's Foldable and Traversable for Array
instance Foldable (Array i) where
  foldr f z a = L.foldr f z (arrayElems a)
  length = arrayLength
  null a = arrayLength a == 0
  toList = arrayElems

instance Ix i => Traversable (Array i) where
  traverse f a = fmap (listArray (bounds a)) (traverse f (elems a))

-- base's Prelude: error without a call stack
errorWithoutStackTrace :: [Char] -> a
errorWithoutStackTrace s = error s
