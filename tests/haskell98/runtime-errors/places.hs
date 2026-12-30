-- Where a match fails, and what it was: GHC's messages.
{-# LANGUAGE LambdaCase, MultiWayIf, ScopedTypeVariables #-}
import Control.Exception
import qualified Data.Map as M
tr n v = do { r <- try (evaluate v); putStrLn (n ++ ": " ++ either (\(e :: SomeException) -> show e) (show :: Int -> String) r) }
data T = A { fa :: Int } | B { fb :: Int } | C deriving (Show, Eq)
class K a where { k1 :: a -> Int; k2 :: a -> Int }
instance K Bool where k1 _ = 1
f1 :: Int -> Int -> Int
f1 1 2 = 3
f1 2 x
  | x > 3 = 1
  | x < 0 = 2
f1 4 4 = z where z = 5
x `op` 3 = x + 1
x +++ 3 = x + 1
op2 (Just y) = y
f3 (A 1)
  = 2
f3 (B n) = case n of
  1 -> 2
  2 | n > 5 -> 3
main = do
  tr "f1" (f1 9 9); tr "f1b" (f1 2 1); tr "op" (5 `op` 4); tr "op1" (5 +++ 4); tr "op2" (op2 Nothing); tr "f3" (f3 C); tr "f3b" (f3 (B 2))
  tr "fa" (fa (B 1)); tr "upd" (fb ((A 1) { fb = 3 }))
  tr "lc" ((\case { 1 -> 2 }) (3 :: Int)); tr "mw" (let q = 1 :: Int in if | q > 1 -> 2 | q < 0 -> 3)
  tr "k2" (k2 True)
  tr "missing" (fa A {})
  let [a, b] = [1, 2, 3]
      (c, Just d) = (1, Nothing)
      g 0 = 1
      e : _ = []
      _ : h@(_ : _) = [1]
  tr "a" a; tr "d" d; tr "g" (g 5); tr "e" e; tr "h" (length h)
  tr "do" (maybe 0 id (do { Just x <- [Nothing] `seq` Just (Nothing :: Maybe Int); return x }))
  tr "lam2" ((\1 [x] -> x) 1 [2, 3])
  tr "where" w;
  where w = case 5 of { x | x > 6 -> 1 }
