module Main where

main :: IO ()
main = do
  name <- getLine
  let n = length name
  putStrLn "Hello " ++ name
  return n
