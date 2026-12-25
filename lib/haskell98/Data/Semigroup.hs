{-# LANGUAGE DerivingStrategies, GeneralizedNewtypeDeriving, StandaloneDeriving #-}
-- Data.Semigroup (base): Semigroup (PreludeModern's, with sconcat and
-- stimes), and the semigroup newtypes.
module Data.Semigroup (
    Semigroup((<>), sconcat, stimes), stimesMonoid, stimesIdempotent,
    stimesIdempotentMonoid, cycle1, mtimesDefault,
    Min(Min, getMin), Max(Max, getMax), First(First, getFirst),
    Last(Last, getLast), WrappedMonoid(WrapMonoid, unwrapMonoid),
    Dual(Dual, getDual), Endo(Endo, appEndo), All(All, getAll),
    Any(Any, getAny), Sum(Sum, getSum), Product(Product, getProduct),
    diff, Arg(Arg), ArgMin, ArgMax, NonEmpty((:|))
  ) where

import PreludeModern
import Data.Monoid (Dual(..), Endo(..), All(..), Any(..), Sum(..), Product(..))


stimesMonoid :: (Integral b, Monoid a) => b -> a -> a
stimesMonoid n x = if n == 0 then mempty else stimes n x

-- x <> x = x: n copies are one (n > 0)
stimesIdempotent :: Integral b => b -> a -> a
stimesIdempotent n x
  | n <= 0 = error "stimesIdempotent: positive multiplier expected"
  | otherwise = x

stimesIdempotentMonoid :: (Integral b, Monoid a) => b -> a -> a
stimesIdempotentMonoid n x = case compare n 0 of
  LT -> error "stimesIdempotentMonoid: negative multiplier"
  EQ -> mempty
  GT -> x

mtimesDefault :: (Integral b, Monoid a) => b -> a -> a
mtimesDefault = stimesMonoid

cycle1 :: Semigroup m => m -> m
cycle1 xs = xs' where xs' = xs <> xs'

diff :: Semigroup m => m -> Endo m
diff = Endo . (<>)

newtype Min a = Min { getMin :: a } deriving (Eq, Ord, Show, Read, Bounded)
newtype Max a = Max { getMax :: a } deriving (Eq, Ord, Show, Read, Bounded)
newtype First a = First { getFirst :: a } deriving (Eq, Ord, Show, Read, Bounded)
newtype Last a = Last { getLast :: a } deriving (Eq, Ord, Show, Read, Bounded)
newtype WrappedMonoid m = WrapMonoid { unwrapMonoid :: m } deriving (Eq, Ord, Show, Read)

instance Ord a => Semigroup (Min a) where
  Min a <> Min b = Min (min a b)
instance (Ord a, Bounded a) => Monoid (Min a) where
  mempty = Min maxBound

instance Ord a => Semigroup (Max a) where
  Max a <> Max b = Max (max a b)
instance (Ord a, Bounded a) => Monoid (Max a) where
  mempty = Max minBound

instance Semigroup (First a) where
  a <> _ = a
instance Semigroup (Last a) where
  _ <> b = b

instance Monoid m => Semigroup (WrappedMonoid m) where
  WrapMonoid a <> WrapMonoid b = WrapMonoid (a `mappend` b)
instance Monoid m => Monoid (WrappedMonoid m) where
  mempty = WrapMonoid mempty

instance Functor Min where fmap f (Min a) = Min (f a)
instance Functor Max where fmap f (Max a) = Max (f a)
instance Functor First where fmap f (First a) = First (f a)
instance Functor Last where fmap f (Last a) = Last (f a)

instance Foldable Min where foldMap f (Min a) = f a
instance Foldable Max where foldMap f (Max a) = f a
instance Foldable First where foldMap f (First a) = f a
instance Foldable Last where foldMap f (Last a) = f a
instance Traversable Min where traverse f (Min a) = Min <$> f a
instance Traversable Max where traverse f (Max a) = Max <$> f a
instance Traversable First where traverse f (First a) = First <$> f a
instance Traversable Last where traverse f (Last a) = Last <$> f a

instance Applicative Min where
  pure = Min
  Min f <*> Min a = Min (f a)
instance Applicative Max where
  pure = Max
  Max f <*> Max a = Max (f a)
instance Applicative First where
  pure = First
  First f <*> First a = First (f a)
instance Applicative Last where
  pure = Last
  Last f <*> Last a = Last (f a)
instance Monad Min where Min a >>= f = f a
instance Monad Max where Max a >>= f = f a
instance Monad First where First a >>= f = f a
instance Monad Last where Last a >>= f = f a

-- Arg a b: compared on a only (for ArgMin, ArgMax)
data Arg a b = Arg a b deriving (Show, Read)
type ArgMin a b = Min (Arg a b)
type ArgMax a b = Max (Arg a b)

instance Eq a => Eq (Arg a b) where
  Arg a _ == Arg b _ = a == b
instance Ord a => Ord (Arg a b) where
  compare (Arg a _) (Arg b _) = compare a b
  min x@(Arg a _) y@(Arg b _) = if a <= b then x else y
  max x@(Arg a _) y@(Arg b _) = if a >= b then x else y

instance Functor (Arg a) where fmap f (Arg x a) = Arg x (f a)
instance Foldable (Arg a) where foldMap f (Arg _ a) = f a
instance Traversable (Arg a) where traverse f (Arg x a) = Arg x <$> f a

-- base's numeric instances
instance Num a => Num (Min a) where
  Min x + Min y = Min (x + y)
  Min x - Min y = Min (x - y)
  Min x * Min y = Min (x * y)
  negate (Min x) = Min (negate x)
  abs (Min x) = Min (abs x)
  signum (Min x) = Min (signum x)
  fromInteger n = Min (fromInteger n)
instance Num a => Num (Max a) where
  Max x + Max y = Max (x + y)
  Max x - Max y = Max (x - y)
  Max x * Max y = Max (x * y)
  negate (Max x) = Max (negate x)
  abs (Max x) = Max (abs x)
  signum (Max x) = Max (signum x)
  fromInteger n = Max (fromInteger n)

deriving newtype instance Bounded m => Bounded (WrappedMonoid m)
instance Enum a => Enum (Min a) where
  succ (Min a) = Min (succ a)
  pred (Min a) = Min (pred a)
  toEnum = Min . toEnum
  fromEnum (Min a) = fromEnum a
  enumFrom (Min a) = map Min (enumFrom a)
  enumFromThen (Min a) (Min b) = map Min (enumFromThen a b)
  enumFromTo (Min a) (Min b) = map Min (enumFromTo a b)
  enumFromThenTo (Min a) (Min b) (Min c) = map Min (enumFromThenTo a b c)
instance Enum a => Enum (Max a) where
  succ (Max a) = Max (succ a)
  pred (Max a) = Max (pred a)
  toEnum = Max . toEnum
  fromEnum (Max a) = fromEnum a
  enumFrom (Max a) = map Max (enumFrom a)
  enumFromThen (Max a) (Max b) = map Max (enumFromThen a b)
  enumFromTo (Max a) (Max b) = map Max (enumFromTo a b)
  enumFromThenTo (Max a) (Max b) (Max c) = map Max (enumFromThenTo a b c)
instance Enum a => Enum (First a) where
  succ (First a) = First (succ a)
  pred (First a) = First (pred a)
  toEnum = First . toEnum
  fromEnum (First a) = fromEnum a
  enumFrom (First a) = map First (enumFrom a)
  enumFromThen (First a) (First b) = map First (enumFromThen a b)
  enumFromTo (First a) (First b) = map First (enumFromTo a b)
  enumFromThenTo (First a) (First b) (First c) = map First (enumFromThenTo a b c)
instance Enum a => Enum (Last a) where
  succ (Last a) = Last (succ a)
  pred (Last a) = Last (pred a)
  toEnum = Last . toEnum
  fromEnum (Last a) = fromEnum a
  enumFrom (Last a) = map Last (enumFrom a)
  enumFromThen (Last a) (Last b) = map Last (enumFromThen a b)
  enumFromTo (Last a) (Last b) = map Last (enumFromTo a b)
  enumFromThenTo (Last a) (Last b) (Last c) = map Last (enumFromThenTo a b c)
instance Enum a => Enum (WrappedMonoid a) where
  succ (WrapMonoid a) = WrapMonoid (succ a)
  pred (WrapMonoid a) = WrapMonoid (pred a)
  toEnum = WrapMonoid . toEnum
  fromEnum (WrapMonoid a) = fromEnum a
  enumFrom (WrapMonoid a) = map WrapMonoid (enumFrom a)
  enumFromThen (WrapMonoid a) (WrapMonoid b) = map WrapMonoid (enumFromThen a b)
  enumFromTo (WrapMonoid a) (WrapMonoid b) = map WrapMonoid (enumFromTo a b)
  enumFromThenTo (WrapMonoid a) (WrapMonoid b) (WrapMonoid c) = map WrapMonoid (enumFromThenTo a b c)
