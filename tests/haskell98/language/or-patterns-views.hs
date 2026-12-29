{-# LANGUAGE OrPatterns, ViewPatterns #-}
-- Views and lazy patterns as an or-pattern's alternatives.
module Main where

f :: (Eq a, Show a) => a -> a -> Bool
f a (((== a) -> True) ; (show -> "8")) = True
f _ _ = False

g :: [Int] -> Int
g ys = case ys of
  (_:2:_ ; 1:_) | length ys /= 2 -> 1
  ([1,2] ; 1:3:_) -> 2
  _ ; _ -> 3

h :: Maybe Int -> Int
h x = case x of
  ((fmap (> 3) -> Just True); Nothing) -> 1
  Just (1; 2; (even -> True)) -> 2
  _ -> 3

first :: Monad m => m Ordering -> m Ordering -> m Ordering
first m n = do
  (~LT; EQ) <- m
  (LT; EQ; GT) <- n
  m

main :: IO ()
main = do
  print [f 4 4, f 3 8, f 3 4 :: Bool]
  print (map g [[0,2,4], [1,3], [1,2], [1,2,3], [5]])
  print (map h [Just 5, Nothing, Just 1, Just 0, Just 3])
  first (return GT) (return LT) >>= print
