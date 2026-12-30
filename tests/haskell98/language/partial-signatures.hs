{-# LANGUAGE PartialTypeSignatures, NamedWildCards, ScopedTypeVariables, RankNTypes #-}
import qualified Data.Map as M
f :: _ -> Int -> a -> a
f x y z = if x then z else z
h :: _ => a -> String
h x = show x ++ "!"
k :: (Show a, _) => a -> _
k x = (show x, x == x)
same :: _a -> _a -> (_a, _)
same x y = (x, y && True)
scoped :: forall a. Show a => [a] -> _
scoped xs = concat (go xs)
  where go :: [a] -> _
        go = map show
local :: Int -> Int
local n = go n 0
  where
    go :: _ -> Int -> _
    go 0 acc = acc
    go m acc = go (m - 1) (acc + m)
rec1 :: _ -> Bool
rec1 0 = True
rec1 n = rec2 (n - 1 :: Int)
rec2 :: Int -> _
rec2 0 = False
rec2 n = rec1 (n - 1)
m :: M.Map _ [Int]
m = M.fromList [("a", [1]), ("b", [2, 3])]
poly :: (forall a. [a] -> [a]) -> _
poly g = (g [True, False], g "ab")
main :: IO _
main = do
  print (f True 1 'c', h 1, k 'x')
  print (same True False, scoped [1, 2], local 10, rec1 4)
  print m
  print (poly reverse)
  print (read "[1,2]" :: [Int]) >>= \() -> print (fromIntegral (3 :: Int) + 1 :: Double)
  let g :: _ -> _
      g x = (x, x)
  print (g 'a', g True)
  print ((map fromIntegral [1 :: Int, 2] :: [_]) == [1.5 :: Double])
