{-# LANGUAGE MultiParamTypeClasses #-}
module NullaryClassA where
class Riemann where
  zeta :: Int -> Int
  hyp :: String
  hyp = "default"
viaLib :: Riemann => Int -> Int
viaLib n = zeta (zeta n)
