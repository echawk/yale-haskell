-- Control.Applicative.Backwards (transformers): an applicative functor
-- whose effects run in the reverse order.
module Control.Applicative.Backwards (Backwards(Backwards, forwards)) where

import Control.Applicative (Alternative(..), liftA2)
import Data.Functor.Classes


newtype Backwards f a = Backwards { forwards :: f a }

instance Functor f => Functor (Backwards f) where
  fmap f (Backwards a) = Backwards (fmap f a)

instance Applicative f => Applicative (Backwards f) where
  pure a = Backwards (pure a)
  Backwards f <*> Backwards a = Backwards (liftA2 (\x g -> g x) a f)

instance Alternative f => Alternative (Backwards f) where
  empty = Backwards empty
  Backwards a <|> Backwards b = Backwards (a <|> b)

instance Foldable f => Foldable (Backwards f) where
  foldr f z (Backwards t) = foldr f z t

instance Traversable f => Traversable (Backwards f) where
  traverse f (Backwards t) = fmap Backwards (traverse f t)

instance Eq1 f => Eq1 (Backwards f) where
  liftEq eq (Backwards x) (Backwards y) = liftEq eq x y
instance (Eq1 f, Eq a) => Eq (Backwards f a) where (==) = eq1
instance Ord1 f => Ord1 (Backwards f) where
  liftCompare cmp (Backwards x) (Backwards y) = liftCompare cmp x y
instance (Ord1 f, Ord a) => Ord (Backwards f a) where compare = compare1
instance Read1 f => Read1 (Backwards f) where
  liftReadsPrec rp rl = readsData (readsUnaryWith (liftReadsPrec rp rl) "Backwards" Backwards)
instance (Read1 f, Read a) => Read (Backwards f a) where readsPrec = readsPrec1
instance Show1 f => Show1 (Backwards f) where
  liftShowsPrec sp sl d (Backwards x) = showsUnaryWith (liftShowsPrec sp sl) "Backwards" d x
instance (Show1 f, Show a) => Show (Backwards f a) where showsPrec = showsPrec1
