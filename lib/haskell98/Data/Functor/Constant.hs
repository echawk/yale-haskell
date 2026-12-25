-- Data.Functor.Constant (transformers): the constant functor, which
-- unlike base's Const is Foldable and Traversable over nothing.
module Data.Functor.Constant (Constant(Constant, getConstant)) where

import Prelude hiding (foldr)
import PreludeModern
import Data.Functor.Classes
import Data.Bifunctor (Bifunctor(first, second))
import Data.Bifoldable (Bifoldable(bifoldMap))
import Data.Bitraversable (Bitraversable(bitraverse))

newtype Constant a b = Constant { getConstant :: a } deriving (Eq, Ord)

instance Show a => Show (Constant a b) where
  showsPrec d (Constant x) = showParen (d > 10) (showString "Constant " . showsPrec 11 x)

instance Functor (Constant a) where
  fmap _ (Constant x) = Constant x

instance Foldable (Constant a) where
  foldMap _ _ = mempty
  foldr _ z _ = z

instance Traversable (Constant a) where
  traverse _ (Constant x) = pure (Constant x)

instance Semigroup a => Semigroup (Constant a b) where
  Constant x <> Constant y = Constant (x <> y)

instance Monoid a => Monoid (Constant a b) where
  mempty = Constant mempty

instance Monoid a => Applicative (Constant a) where
  pure _ = Constant mempty
  Constant x <*> Constant y = Constant (x <> y)

instance Read a => Read (Constant a b) where
  readsPrec = readsData (readsUnaryWith readsPrec "Constant" Constant)

instance Eq2 Constant where
  liftEq2 eq _ (Constant x) (Constant y) = eq x y
instance Ord2 Constant where
  liftCompare2 cmp _ (Constant x) (Constant y) = cmp x y
instance Read2 Constant where
  liftReadsPrec2 rp _ _ _ = readsData (readsUnaryWith rp "Constant" Constant)
instance Show2 Constant where
  liftShowsPrec2 sp _ _ _ d (Constant x) = showsUnaryWith sp "Constant" d x

instance Eq a => Eq1 (Constant a) where liftEq = liftEq2 (==)
instance Ord a => Ord1 (Constant a) where liftCompare = liftCompare2 compare
instance Read a => Read1 (Constant a) where liftReadsPrec = liftReadsPrec2 readsPrec readList
instance Show a => Show1 (Constant a) where liftShowsPrec = liftShowsPrec2 showsPrec showList

instance Bifunctor Constant where
  first f (Constant x) = Constant (f x)
  second _ (Constant x) = Constant x
instance Bifoldable Constant where
  bifoldMap f _ (Constant a) = f a
instance Bitraversable Constant where
  bitraverse f _ (Constant a) = Constant <$> f a
