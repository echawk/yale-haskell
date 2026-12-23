module Main where

f :: Maybe Int -> Int
f (Just x y) = x
f Nothing = "a"

main :: IO ()
main = print (f Nothing)
