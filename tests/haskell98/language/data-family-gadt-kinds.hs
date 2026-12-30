-- data family instances in GADT syntax, with a kind signature
{-# LANGUAGE GADTs, TypeFamilies, PolyKinds, DataKinds, RankNTypes #-}
module Main where
import Data.Kind
data family Nat :: k -> k -> Type
newtype instance Nat (a :: k -> Type) :: (k -> Type) -> Type where
  Nat :: (forall xx. f xx -> g xx) -> Nat f g
data family D a b
data instance D Int :: Type -> Type where
  D1 :: Int -> D Int Bool
  D2 :: b -> D Int b
r :: Nat [] Maybe
r = Nat (\xs -> case xs of { [] -> Nothing; (x:_) -> Just x })
app :: Nat f g -> f a -> g a
app (Nat f) = f
main = do
  print (app r "abc", app r ([] :: [Int]))
  case D2 'x' of D2 c -> print c
