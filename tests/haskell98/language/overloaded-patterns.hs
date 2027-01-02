{-# LANGUAGE NoMonomorphismRestriction #-}
module Main where
import Data.List
(a, b) = (1, 2)
[x, y] = map (* 2) [3, 4]
main = do
  print (a :: Int, a :: Double, b + 0.5)
  print (x :: Int, y :: Double)
  let (p, q) = span (< 3) [1, 2, 3, 4]
      n = 3
  print (sum p :: Int, sum p :: Double, genericLength q * n * 1.5, n :: Int)
