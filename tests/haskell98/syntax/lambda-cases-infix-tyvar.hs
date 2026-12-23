-- \cases, n+k patterns, an infix type variable, rec (GHC 9.4).
{-# LANGUAGE LambdaCase, BlockArguments, DoRec, NPlusKPatterns #-}
module Main where
import Data.Function ((&))
f1 :: forall m a b. (a `m` b) -> ((a `m` b) -> a) -> a
f1 x g = g x
cmp :: Int -> Int -> String
cmp = \cases
  0 0 -> "zeros"
  x y | x > y -> "gt"
      | x < y -> "lt"
  _ _ -> z where z = "eq"
h :: Int -> Int
h x = case x of
  3 -> 1
  (n+6) -> n
  _ -> -1
main = do
  putStrLn (cmp 0 0 ++ cmp 1 2 ++ cmp 2 1 ++ cmp 3 3)
  putStrLn \cases | 1 < 1 -> "foo"
                  | otherwise -> "bar"
  print (map h [3,4,5,10,0])
  print (f1 (3 :: Int, 'c') fst)
  rec let xs = 1 : ys
      ys <- return (take 3 xs)
  print ys
  putStrLn $ [1,2] & \cases
    [a,b] | a == b -> "same"
    _ -> "other"
