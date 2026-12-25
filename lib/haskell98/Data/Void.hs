{-# LANGUAGE EmptyCase #-}
-- Data.Void (base)
module Data.Void (Void, absurd, vacuous) where

import PreludeModern (Semigroup((<>)))
import Ix (Ix(range, index, inRange))
import Control.Exception (Exception)

-- (its Generic instance is in GHC.Generics)
data Void

instance Eq Void where _ == _ = True
instance Ord Void where compare _ _ = EQ
instance Show Void where show = absurd

absurd :: Void -> a
absurd v = v `seq` error "Data.Void.absurd"

vacuous :: Functor f => f Void -> f a
vacuous = fmap absurd

instance Read Void where readsPrec _ _ = []
instance Ix Void where
  range _ = []
  index _ = absurd
  inRange _ = absurd
  rangeSize _ = 0
instance Semigroup Void where a <> _ = a
instance Exception Void
