module Main where

import Data.IORef

main :: IO ()
main = do
  r <- newIORef (0 :: Int)
  modifyIORef r (+ "1")
  n <- readIORef r
  putStrLn n
  let xs = [1, 2, 3] :: [Int]
  mapM_ putStrLn xs
