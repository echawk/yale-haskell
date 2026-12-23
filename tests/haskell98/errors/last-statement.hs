module Main where

g :: Int -> String
g n = show n

main :: IO ()
main = do
  let s = g "3"
      t = g 3 4
  return 5
