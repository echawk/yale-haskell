module Main where

f :: Int -> Int -> Int
f x y = x + y

main :: IO ()
main = print (f 1 + 2)
