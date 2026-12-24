-- A class with no parameters, from another module: a default, a constraint.
{-# LANGUAGE MultiParamTypeClasses, FlexibleContexts, FlexibleInstances #-}
module Main where
import NullaryClassA
instance Riemann where { zeta n = n * 2; hyp = "assumed" }
instance Show (Int -> Int) where show _ = "<fn>"
prime :: Riemann => Int -> Bool
prime n = zeta n > 10
local = map prime [1, 10]
main = do { print local; putStrLn hyp; print (viaLib 4) }
