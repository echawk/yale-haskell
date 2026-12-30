-- M.+ and M.:~: in types
{-# LANGUAGE DataKinds, TypeOperators, NoStarIsType #-}
module Main where
import qualified GHC.TypeLits as T
import GHC.TypeLits (natVal, KnownNat)
import qualified Data.Type.Equality as E
import qualified GHC.Generics as G
import Data.Proxy
f :: Int E.:~: a -> a -> Int
f E.Refl x = x
type Big n = (n T.* 2) T.+ 1
g :: (Maybe G.:*: []) Int -> Int
g (Just a G.:*: b) = a + sum b
g (Nothing G.:*: b) = sum b
main = do
  print (f E.Refl 3, natVal (Proxy :: Proxy (Big 20)), natVal (Proxy @(2 T.^ 10)))
  print (g (Just 1 G.:*: [2,3]))
