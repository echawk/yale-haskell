{-# LANGUAGE OrPatterns #-}
-- Or-patterns (GHC 9.12): the output is worked out by hand from GHC's User
-- Guide, section "Or-Patterns", as GHC 9.4 has none.
module Main where

data T = A | B | C Int | D deriving Show

h :: Int -> Int
h x = case x of
  3 -> 1
  4; 5 -> 2
  _ -> 0

g :: T -> String
g t = case t of
  A; B -> "a or b"
  C 1; C 2; D | show t /= "D" -> "small c"
              | otherwise -> "d"
  C _ -> "big c"

main :: IO ()
main = do
  print (map h [3, 4, 5, 6])
  mapM_ (putStrLn . g) [A, B, C 1, C 2, C 3, D]
