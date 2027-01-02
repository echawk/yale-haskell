-- A failed assert throws AssertionFailed, with where it was called.
module Main where
import Control.Exception
f :: Int -> Int
f x = assert (x > 0) x
firstLine :: (Show a, Show b) => Either a b -> String
firstLine = head . lines . show

main :: IO ()
main = do
  print (f 1)
  r <- try (evaluate (f (-1))) :: IO (Either AssertionFailed Int)
  putStrLn (firstLine r)
  print (length (lines (either show show r)))
  r <- try (throwIO (AssertionFailed "own")) :: IO (Either AssertionFailed Int)
  print r
  r <- try (evaluate (map (`assert` 'x') [True, False] !! 1)) :: IO (Either SomeException Char)
  putStrLn (firstLine r)
  print (assert (f 2 == 2) "ok")
