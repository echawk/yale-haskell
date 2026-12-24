-- Refl from testEquality, eqT and sameNat, in case, do and clauses.
{-# LANGUAGE GADTs, DataKinds, TypeOperators, RankNTypes, ScopedTypeVariables, KindSignatures #-}
module Main where
import Data.Type.Equality
import Data.Typeable
import GHC.TypeLits
import Data.Kind (Type)
data Ty a where
  TI :: Ty Int
  TD :: Ty Double
  TL :: Ty a -> Ty [a]
instance TestEquality Ty where
  testEquality TI TI = Just Refl
  testEquality TD TD = Just Refl
  testEquality (TL a) (TL b) = case testEquality a b of
    Just Refl -> Just Refl
    Nothing -> Nothing
  testEquality _ _ = Nothing
data Dyn where Dyn :: Ty a -> a -> Dyn
fromDyn :: Ty a -> Dyn -> Maybe a
fromDyn t (Dyn t' x) = do
  Refl <- testEquality t t'
  Just x
zero :: Ty a -> a
zero TI = 0
zero TD = 0
zero (TL _) = []
half :: a :~: Double -> a
half Refl = 1 / 2
sumD :: forall a. Typeable a => [a] -> Maybe Double
sumD xs = case eqT :: Maybe (a :~: Double) of
  Just Refl -> Just (sum xs * 2)
  Nothing -> Nothing
castWith' :: (a :~: b) -> a -> b
castWith' Refl x = x
symm :: (a :~: b) -> (b :~: a)
symm Refl = Refl
transs :: (a :~: b) -> (b :~: c) -> (a :~: c)
transs Refl Refl = Refl
same :: forall n m. (KnownNat n, KnownNat m) => Proxy n -> Proxy m -> String
same p q = case sameNat p q of
  Just Refl -> "same " ++ show (natVal (Proxy :: Proxy n))
  Nothing -> "different"
showEq :: Show a => (a :~: c) -> c -> String
showEq Refl x = show x
main :: IO ()
main = do
  print (fromDyn TI (Dyn TI 3), fromDyn TD (Dyn TI 3), fromDyn (TL TD) (Dyn (TL TD) [1.5]))
  print (zero TI, zero TD, zero (TL TI))
  print (half Refl, sumD [1, 2.5 :: Double], sumD "ab")
  print (castWith' (transs Refl (symm Refl)) 'x')
  putStrLn (same (Proxy :: Proxy 3) (Proxy :: Proxy 3) ++ ", " ++ same (Proxy :: Proxy 3) (Proxy :: Proxy 4))
  putStrLn (showEq Refl 'q')
