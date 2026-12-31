-- GHC.TypeNats (base): type-level naturals and their arithmetic.
{-# LANGUAGE FlexibleInstances, TypeFamilies, TypeOperators, DataKinds, UndecidableInstances, PolyKinds, RankNTypes, ScopedTypeVariables, NoStarIsType, ExistentialQuantification #-}
module GHC.TypeNats (
    Nat, Natural, KnownNat(natSing), SNat, natVal, fromSNat,
    withKnownNat, withSomeSNat,
    KnownBits(bitsValue), BitsValue(..), type (+), type (*), type (^), type (-), type (<=?), type (<=), Div, Mod, Log2, CmpNat,
    SomeNat(..), someNatVal, sameNat, cmpNat, OrderingI(..)
  ) where

import Numeric.Natural (Natural)
import Unsafe.Coerce (unsafeCoerce)
import Data.Proxy (Proxy(..))
import Data.Type.Equality ((:~:)(..))
import GHC.TypeOrd (OrderingI(..))
import PreludeCore (TypeNat, TypeB0, TypeB1, PromotedNil, PromotedCons)

type Nat = Natural

newtype SNat n = UnsafeSNat Natural

instance Show (SNat n) where
  showsPrec p (UnsafeSNat n) = showParen (p > 10) (showString "SNat @" . showsPrec 11 n)

class KnownNat n where
  natSing :: SNat n

fromSNat :: SNat n -> Natural
fromSNat (UnsafeSNat n) = n

-- KnownNat n's dictionary is its one method, natSing (as GHC's): an
-- SNat n is one (reflection's reifyNat)
newtype WithKnownNat n r = WithKnownNat (KnownNat n => r)

withKnownNat :: forall n r. SNat n -> (KnownNat n => r) -> r
withKnownNat sn k = unsafeCoerce (WithKnownNat k :: WithKnownNat n r) sn

withSomeSNat :: forall r. Natural -> (forall n. SNat n -> r) -> r
withSomeSNat n k = k (UnsafeSNat n)

natVal :: KnownNat n => proxy n -> Natural
natVal p = fromSNat (sing p)
  where sing :: KnownNat n => proxy n -> SNat n
        sing _ = natSing

-- A type-level natural literal is TypeNat of its binary digits, least
-- significant first (parser/type-parser.mumble's type-literal-bits).
newtype BitsValue bs = BitsValue Integer

class KnownBits bs where
  bitsValue :: BitsValue bs

instance KnownBits PromotedNil where
  bitsValue = BitsValue 0
-- (one instance for PromotedCons: one-parameter instances are by type
-- constructor; the digit is KnownBit's)
instance (KnownBit b, KnownBits bs) => KnownBits (PromotedCons b bs) where
  bitsValue = twice bitValue bitsValue

newtype BitValue b = BitValue Integer

class KnownBit b where
  bitValue :: BitValue b
instance KnownBit TypeB0 where
  bitValue = BitValue 0
instance KnownBit TypeB1 where
  bitValue = BitValue 1

twice :: BitValue b -> BitsValue bs -> BitsValue (PromotedCons b bs)
twice (BitValue b) (BitsValue n) = BitsValue (2 * n + b)

instance KnownBits bs => KnownNat (TypeNat bs) where
  natSing = natOf bitsValue

natOf :: BitsValue bs -> SNat (TypeNat bs)
natOf (BitsValue n) = UnsafeSNat (fromInteger n)

-- Computed by the compiler (util/type-utils.mumble's reduce-type-lits-app).
infixl 6 +, -
infixl 7 *, `Div`, `Mod`
infixr 8 ^
infix 4 <=?
type family (a :: Nat) + (b :: Nat) :: Nat
type family (a :: Nat) * (b :: Nat) :: Nat
type family (a :: Nat) ^ (b :: Nat) :: Nat
type family (a :: Nat) - (b :: Nat) :: Nat
type family Div (a :: Nat) (b :: Nat) :: Nat
type family Mod (a :: Nat) (b :: Nat) :: Nat
type family Log2 (a :: Nat) :: Nat
type family CmpNat (a :: Nat) (b :: Nat) :: Ordering
type family (a :: Nat) <=? (b :: Nat) :: Bool

-- A natural number known only at run time.
data SomeNat = forall n. KnownNat n => SomeNat (Proxy n)

someNatVal :: Natural -> SomeNat
someNatVal n = withSomeSNat n (\sn -> withKnownNat sn (SomeNat (proxyOf sn)))
  where proxyOf :: SNat n -> Proxy n
        proxyOf _ = Proxy

someNatNatural :: SomeNat -> Natural
someNatNatural (SomeNat p) = natVal p

instance Eq SomeNat where
  a == b = someNatNatural a == someNatNatural b
instance Ord SomeNat where
  compare a b = compare (someNatNatural a) (someNatNatural b)
instance Show SomeNat where
  showsPrec p n = showsPrec p (someNatNatural n)
instance Read SomeNat where
  readsPrec p xs = [ (someNatVal a, ys) | (a, ys) <- readsPrec p xs ]

-- Just Refl when the two numbers are equal
sameNat :: (KnownNat a, KnownNat b) => proxy1 a -> proxy2 b -> Maybe (a :~: b)
sameNat x y
  | natVal x == natVal y = Just (unsafeCoerce Refl)
  | otherwise            = Nothing

-- How the two numbers compare
cmpNat :: (KnownNat a, KnownNat b) => proxy1 a -> proxy2 b -> OrderingI a b
cmpNat x y = case compare (natVal x) (natVal y) of
  EQ -> unsafeCoerce (EQI :: OrderingI 0 0)
  LT -> unsafeCoerce (LTI :: OrderingI 0 1)
  GT -> unsafeCoerce (GTI :: OrderingI 1 0)

-- (n <= m is a synonym of (): not checked, util/signature.mumble)
type a <= b = ()
