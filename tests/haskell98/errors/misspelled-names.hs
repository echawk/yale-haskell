module Main where

import qualified Data.Map as M

data Shape = Circle Double | Square Double

area :: Shape -> Double
area (Circel r) = 3 * r
area (Square s) = s * s

names :: [String]
names = sort ["b", "a"]

main :: IO ()
main = do
  forM_ names putStrLn
  print (M.lokup 1 M.empty)
  print (maximun [1, 2])
  print (names <&> length)
