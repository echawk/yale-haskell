{-# LANGUAGE DataKinds, GADTs, TypeFamilies, TypeOperators, UndecidableInstances #-}
-- A library module whose constructors' contexts have equalities (OrderingI's),
-- compiled by a process of its own: what a match on them gives.
module Main where
import GHC.TypeLits
import Data.Type.Ord (Compare)
import Data.Type.Equality
import Data.Proxy

data Less = Less deriving Show
type family Pick (o :: Ordering) where { Pick 'LT = Less; Pick 'EQ = Int; Pick 'GT = Bool }

pick :: OrderingI a b -> Pick (Compare a b)
pick LTI = Less
pick EQI = 0 :: Int
pick GTI = True

same :: a :~: b -> [a] -> [b]
same Refl xs = xs

main :: IO ()
main = do
  print (pick (cmpNat (Proxy :: Proxy 2) (Proxy :: Proxy 3)))
  print (pick (cmpNat (Proxy :: Proxy 3) (Proxy :: Proxy 3)))
  print (pick (cmpNat (Proxy :: Proxy 4) (Proxy :: Proxy 3)))
  putStrLn (same Refl "same")
