{-# LANGUAGE NoMonomorphismRestriction #-}
module Main where
import Data.List (genericLength)
plus = (+)
showAll = map show
three = 3
total = foldr plus 0
avg xs = total xs / genericLength xs
main :: IO ()
main = do
  print (plus 1 2 :: Int, plus 1.5 2.5 :: Double)
  print (showAll [1, 2 :: Int], showAll "ab")
  print (three :: Int, three :: Double)
  let twice = \x -> x + x
      sh = show
  print (twice (2 :: Int), twice (1.5 :: Double))
  putStrLn (sh True ++ sh 'c')
  print (avg [1, 2, 3 :: Double])
