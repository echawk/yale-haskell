{-# LANGUAGE TypeFamilies, AllowAmbiguousTypes, DataKinds, MultiParamTypeClasses, FlexibleInstances #-}
import GHC.OverloadedLabels
import Data.Proxy ( Proxy(..) )
import GHC.TypeLits ( KnownSymbol, symbolVal )
class K x a where k :: a
instance (KnownSymbol x, c ~ Char) => K x [c] where
  k = symbolVal (Proxy :: Proxy x)
main = putStrLn (k @"a")
