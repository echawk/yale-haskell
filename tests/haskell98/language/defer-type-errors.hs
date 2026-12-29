{-# OPTIONS_GHC -fdefer-type-errors #-}
-- What has a type error raises TypeError where it is used; the rest runs.
module Main where
import Control.Exception

class C a where op :: a -> String

good :: Int -> Int
good x = x + y where { y = 1; z = 'a' + 1; w = not 'b' }

bad :: Show a => a -> Int
bad x = length (op x)

noInst = op (3 :: Int)

scope = undefinedThing 4

even', odd' :: Int -> Bool
even' 0 = True
even' n = odd' (n - 1)
odd' 0 = 'x'
odd' n = even' (n - 1)

tryIt :: String -> a -> IO ()
tryIt s v = do
  r <- try (evaluate v)
  putStrLn (s ++ ": " ++ either (\(TypeError m) -> "TypeError, " ++ last (lines m)) (const "fine") r)

main :: IO ()
main = do
  print (good 2)
  tryIt "bad" (bad 'c')
  tryIt "noInst" noInst
  tryIt "scope" scope
  tryIt "even' 0" (even' 0)
  tryIt "even' 1" (even' 1)
  (do r <- try (evaluate (length noInst)) :: IO (Either ErrorCall Int)
      putStrLn ("not reached: " ++ show r))
   `catch` \(TypeError _) -> putStrLn "no ErrorCall"
