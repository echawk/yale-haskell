-- (f :: j -> k) a is f applied to a (the argument was dropped)
{-# LANGUAGE TypeFamilies, DataKinds, PolyKinds, UndecidableInstances #-}
import Data.Kind
import Data.Proxy

data family Other :: k -> k

type Mark :: forall k. k -> k
type family Mark (f :: k) :: k where
  Mark ((f :: j -> k) (a :: j)) = Mark f (Other a)
  Mark f = f

m1 :: Proxy (Mark (Either Int Bool)) -> Proxy (Either (Other Int) (Other Bool))
m1 = id
m2 :: Proxy (Mark Int) -> Proxy Int
m2 = id
m3 :: Proxy (Mark Maybe a) -> Proxy (Maybe a)
m3 = id

main :: IO ()
main = print (m1 Proxy, m2 Proxy, m3 (Proxy :: Proxy (Maybe (Other Int))) )
