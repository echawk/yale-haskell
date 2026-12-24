-- A method's own constraint on the class's variable, in an instance at a
-- type whose own instance needs more.
module Main where

import Data.List (sort)

class Bag f where
  sorted :: Ord a => f a -> f a
class D a where
  fd :: Ord a => [a] -> [a]
  same :: Eq a => a -> a -> Bool
instance D (Maybe a) where
  fd xs = reverse (sort xs)
  same x y = x == y
instance D Int where
  fd = sort
  same = (==)
instance Bag [] where sorted = sort

main :: IO ()
main = do
  print (fd [Just 2, Nothing, Just (1 :: Int)], fd [3, 1, 2 :: Int])
  print (same (Just 'x') Nothing, same (3 :: Int) 3)
  print (sorted "hello")
