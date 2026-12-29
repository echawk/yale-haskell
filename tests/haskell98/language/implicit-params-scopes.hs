-- One function's implicit parameter bound at several types in one
-- definition, bound by a where, and shadowed.
{-# LANGUAGE ImplicitParams #-}
module Main where

size :: (?x :: [a]) => Int -> Int
size n = n + length ?x

scaled :: (?k :: Int) => Int -> Int
scaled n = n * ?k

viaWhere :: Int -> Int
viaWhere y = scaled y + ?k where ?k = y + 1

main :: IO ()
main = do
  print [let ?x = [True, False] in size 3, let ?x = "fred" in size 4]
  print (let ?x = "a" in (let ?x = [(), ()] in size 0) + size 10)
  putStrLn (let ?x = "abc" in show (size 0) ++ (let ?x = [1.5 :: Double] in show (size 0, ?x)) ++ ?x)
  print (viaWhere 3, viaWhere 4)
