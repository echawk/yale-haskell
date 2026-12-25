{-# LANGUAGE DerivingStrategies, GeneralizedNewtypeDeriving, StandaloneDeriving #-}
-- Data.Functor.Identity (base)
module Data.Functor.Identity (Identity(Identity, runIdentity)) where

import PreludeModern
import Data.Bits (Bits, FiniteBits)

newtype Identity a = Identity { runIdentity :: a } deriving (Eq, Ord)

instance Show a => Show (Identity a) where
  showsPrec d (Identity x) = showParen (d > 10) (showString "Identity " . showsPrec 11 x)

instance Functor Identity where
  fmap f (Identity x) = Identity (f x)
  {-# fmap :: Inline #-}

instance Applicative Identity where
  pure = Identity
  Identity f <*> Identity x = Identity (f x)
  {-# pure :: Inline #-}
  {-# (<*>) :: Inline #-}

instance Monad Identity where
  return = Identity
  Identity x >>= k = k x
  _ >> k = k
  {-# return :: Inline #-}
  {-# (>>=) :: Inline #-}
  {-# (>>) :: Inline #-}

instance Foldable Identity where
  foldr f z (Identity x) = f x z

instance Traversable Identity where
  traverse f (Identity x) = fmap Identity (f x)

-- base's numeric instances
instance Num a => Num (Identity a) where
  Identity x + Identity y = Identity (x + y)
  Identity x - Identity y = Identity (x - y)
  Identity x * Identity y = Identity (x * y)
  negate (Identity x) = Identity (negate x)
  abs (Identity x) = Identity (abs x)
  signum (Identity x) = Identity (signum x)
  fromInteger n = Identity (fromInteger n)

-- the wrapped type's other instances, as base has them
deriving newtype instance Bounded a => Bounded (Identity a)
deriving newtype instance Enum a => Enum (Identity a)
deriving newtype instance Ix a => Ix (Identity a)
deriving newtype instance Semigroup a => Semigroup (Identity a)
deriving newtype instance Monoid a => Monoid (Identity a)
deriving newtype instance Real a => Real (Identity a)
deriving newtype instance Integral a => Integral (Identity a)
deriving newtype instance Fractional a => Fractional (Identity a)
deriving newtype instance Floating a => Floating (Identity a)
deriving newtype instance RealFrac a => RealFrac (Identity a)
deriving newtype instance RealFloat a => RealFloat (Identity a)

instance Read a => Read (Identity a) where
  readsPrec d = readParen (d > 10)
    (\r -> [(Identity x, t) | ("Identity", s) <- lex r, (x, t) <- readsPrec 11 s])

deriving newtype instance Bits a => Bits (Identity a)
deriving newtype instance FiniteBits a => FiniteBits (Identity a)
