-- Enum and Bounded for types they cannot be derived for.
module Main where
data T = A Int | B deriving Enum
main :: IO ()
main = print 1
data B = X Int | Y Int deriving Bounded
