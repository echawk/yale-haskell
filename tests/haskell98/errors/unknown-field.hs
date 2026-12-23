module Main where

data P = P { px :: Int, py :: Int } deriving Show

main :: IO ()
main = do
  let p = P { px = 1, pz = 2 }
  print (map px p)
