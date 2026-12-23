module Main where

f x = case x of
  1 -> "one"
  2 -> "two"
   3 -> "three"

main :: IO ()
main = putStrLn (f 1)
