-- instances told apart by the kinds of their types
{-# LANGUAGE DataKinds, TypeFamilies, PolyKinds, UndecidableInstances, AllowAmbiguousTypes, StandaloneKindSignatures, GADTs, RankNTypes, TypeOperators #-}
module Main where
import Data.Kind
import Data.Proxy
import GHC.TypeLits
type family Demote (k :: Type) :: Type where { Demote Symbol = String; Demote Nat = Integer; Demote Bool = Bool; Demote [k] = [Demote k]; Demote (a, b) = (Demote a, Demote b) }
class Reify (a :: k) where reifyK :: Proxy a -> Demote k
instance KnownSymbol s => Reify (s :: Symbol) where reifyK = symbolVal
instance KnownNat n => Reify (n :: Nat) where reifyK = natVal
instance Reify 'True where reifyK _ = True
instance Reify 'False where reifyK _ = False
instance Reify ('[] :: [k]) where reifyK _ = []
instance (Reify x, Reify xs) => Reify (x ': xs) where reifyK _ = reifyK (Proxy :: Proxy x) : reifyK (Proxy :: Proxy xs)
instance (Reify a, Reify b) => Reify '(a, b) where reifyK _ = (reifyK (Proxy :: Proxy a), reifyK (Proxy :: Proxy b))
type F :: k -> Type
type family F a
type instance F (a :: Type) = [a]
type instance F (a :: Symbol) = Proxy a
type family Map (f :: a -> b) (xs :: [a]) :: [b] where { Map f '[] = '[]; Map f (x ': xs) = f x ': Map f xs }
type family Sum' (xs :: [Nat]) :: Nat where { Sum' '[] = 0; Sum' (x ': xs) = x + Sum' xs }
type family If' (c :: Bool) (a :: k) (b :: k) :: k where { If' 'True a b = a; If' 'False a b = b }
type family Fact (n :: Nat) :: Nat where { Fact 0 = 1; Fact n = n GHC.TypeLits.* Fact (n - 1) }
newtype Zn (n :: Nat) = Zn Integer deriving Eq
instance KnownNat n => Show (Zn n) where show (Zn x) = show x ++ " mod " ++ show (natVal (Proxy @n))
instance KnownNat n => Num (Zn n) where
  Zn a + Zn b = mk (a + b); Zn a * Zn b = mk (a * b); negate (Zn a) = mk (negate a); abs = id; signum = id; fromInteger = mk
mk :: forall n. KnownNat n => Integer -> Zn n
mk x = Zn (x `mod` natVal (Proxy @n))
main = do
  print ([1,2] :: F Int, Proxy :: F "x")
  print (natVal (Proxy @(Sum' '[1,2,3])), natVal (Proxy @(Fact 5)), symbolVal (Proxy @(If' (3 <=? 4) "yes" "no")))
  print (3 * 5 + 4 :: Zn 7, negate 1 :: Zn 12)
  case someNatVal 17 of { Just (SomeNat (_ :: Proxy p)) -> print (2 ^ (16 :: Int) :: Zn p); _ -> return () }
