{-# LANGUAGE GHC2021, PolyKinds, TypeFamilies, FunctionalDependencies, UndecidableInstances #-}
module Main where
import Data.Kind
class Monoidy (to :: k0 -> k1 -> Type) (m :: k1)  where
  type MComp to m :: k1 -> k1 -> k0
  type MId   to m :: k0
  munit :: MId to m `to` m
  mjoin :: MComp to m m m `to` m
newtype Sum a = Sum a deriving Show
instance Num a => Monoidy (->) (Sum a) where
  type MComp (->) (Sum a) = (,)
  type MId   (->) (Sum a) = ()
  munit _ = Sum 0
  mjoin (Sum x, Sum y) = Sum $ x + y
main = print (mjoin (munit (), Sum 2))
