{-# LANGUAGE FunctionalDependencies, DataKinds, UndecidableInstances #-}
import Data.Proxy
import GHC.TypeLits
class R s a | s -> a where refl :: p s -> a
instance KnownNat n => R n Integer where refl = natVal
instance KnownSymbol n => R n String where refl = symbolVal
data Z
instance R Z Bool where refl _ = True
instance R [a] Char where refl _ = 'c'
main = do
  print (refl (Proxy :: Proxy 3)); print (refl (Proxy :: Proxy "x")); print (refl (Proxy :: Proxy Z))
