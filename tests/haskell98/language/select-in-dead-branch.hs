-- With the inliner off, a branch for another constructor is still there when
-- its fields are looked for in the value.
module Main where

data T = A Bool !Int | B ![Integer] [Bool] Int | C
  deriving (Eq, Ord, Show)

f :: Int -> T
f n | A False n >= (case A False 255 of
                      A _ p -> B [1, 10] [False] p
                      C -> A True 71
                      B _ p q -> B [7] p q) = C
    | otherwise = A True n

g :: Int
g = case A True 3 of { B _ _ n -> n; A _ n -> n; C -> 0 }

main :: IO ()
main = print (map f [1, 300]) >> print g
