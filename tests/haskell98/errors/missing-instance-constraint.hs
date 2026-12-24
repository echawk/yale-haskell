module Main where
import Data.List (sort)
class D a where
  fd :: Ord a => [a] -> [a]
  bad :: Ord a => a -> Int
instance D (Maybe a) where
  fd xs = sort xs
  bad (Just x) = if x > x then 1 else 2
  bad Nothing = 0
main = print (fd [Just 2, Nothing, Just 1])
