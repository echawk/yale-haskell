-- what an expression quote may hold: records, sections, type application,
-- guards, multi-way if, several clauses in a let.
{-# LANGUAGE TemplateHaskell, LambdaCase, MultiWayIf, TupleSections, TypeApplications, RecordWildCards, BangPatterns, ScopedTypeVariables, NamedFieldPuns #-}
module Main where
import Language.Haskell.TH
import qualified Data.Map as M
import Data.Maybe
data R = R { ra :: Int, rb :: String } deriving (Show, Eq)
main :: IO ()
main = do
  print $([| R { ra = 1, rb = "x" } |])
  print ($([| \r -> r { ra = 9 } |]) (R 1 "k"))
  $([| do { let { a = 3 }; putStrLn "in do"; b <- return (a + 1); print (a * b) } |])
  print ($([| \case { Just x -> x; Nothing -> 0 } |]) (Just 4))
  print $([| if | 1 > (2::Int) -> "a" | otherwise -> "b" |])
  print ($([| (,True) |]) 'c')
  print $([| read @Int "42" |])
  print $([| let { go :: Int -> Int; go 0 = 0; go n | even n = 1 + go (n - 1) | otherwise = go (n - 1) } in go 10 |])
  print $([| [ (x, y) | x <- [1..3], odd x, let { y = x * x } ] |])
  print ($([| \ !x ~(y, _) z@(Just _) -> (x + 1, fromMaybe 0 z) |]) 1 undefined (Just 2))
  print $([| - 5 + (3 :: Int) |])
  print $([| (`div` 2) 10 + (100 `div`) 3 |])
  print $([| case (1 :: Int, "z") of { (n, s) | n > 5 -> "big" | Just k <- lookup n [(1, "one")] , k /= s -> k where { _u = n } ; _ -> "none" } |])
  print ($([| \R{ra = q, rb} -> (q, rb) |]) (R 7 "rr"))
  print ($([| \R{..} -> ra + 1 |]) (R 7 "rr"))
  print $([| M.toList (M.fromList [(1 :: Int, 'a')]) |])
  print $([| (\x -> x) (1.5 :: Double, 'x', "s", ()) |])
  print $([| fmap (+ 1) $ Just 2 |])
  print ($([| \x -> let { (a, b) = x; f' 0 = a; f' _ = b } in f' 0 + f' 1 |]) (3, 4))
