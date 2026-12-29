-- Values that are nothing but themselves: <<loop>> when they are used, and
-- the compiler does not follow them round.  (All of them are bottom by the
-- Report; GHC 9.4 prints the same as far as zs, but runs on without end for a
-- local a = a, so the rest of the expected output is by hand.)
module Main where

import Control.Exception

x :: Int
x = x

zs :: [Int]
zs = tail zs

look :: Show a => a -> IO ()
look v = try (evaluate v) >>= \r -> putStrLn (either (\e -> show (e :: NonTermination)) show r)

main :: IO ()
main = do
  let a = a :: Int
      b = c
      c = b :: [Int]
      d = d :: Maybe Int
      p = let f = snd p in (f, 7 :: Int)
      circle = 1 : circle :: [Int]
  print p
  print (take 3 circle)
  mapM_ look [x, a, length zs, length [a, 1]]
  look (case b of { [] -> 'n'; _ -> 'c' })
  look (maybe 0 (+ 1) d)
  look (foldr (+) 0 b)
