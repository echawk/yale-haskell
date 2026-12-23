module Main where

same :: a -> a -> Bool
same x y = x == y

main :: IO ()
main = print (same 1 2)
