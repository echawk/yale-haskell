module Main where

data T = T

instance Show T where
  shw _ = "T"

instance Eqq T where
  x == y = True

main :: IO ()
main = print T
