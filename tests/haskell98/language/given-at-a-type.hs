{-# LANGUAGE FlexibleContexts, TypeApplications, ScopedTypeVariables, RankNTypes, AllowAmbiguousTypes #-}
-- a signature's constraint on a type without variables (Given Int =>),
-- wanted inside bindings and annotated expressions of its own
module Main where
import GHC.Exts (withDict)

class Given a where given :: a

give :: forall a r. a -> (Given a => r) -> r
give = withDict @(Given a)

len :: Given String => Int
len = length (given :: String)

arg :: Given String => Int
arg = f given where { f :: String -> Int; f = length }

bound :: Given String => String
bound = let { s :: String; s = given } in s ++ s

nested :: Given Int => Int
nested = h * 2 where
  h :: Int
  h = k + 1 where k = given

inList :: Given [Int] => String
inList = show (given :: [Int])

inMaybe :: Given (Maybe Int) => String
inMaybe = show (given :: Maybe Int)

both :: (Given Int, Show a) => a -> String
both x = show x ++ show (given :: Int)

add :: Given Int => [Int] -> [Int]
add = map (\x -> x + (given :: Int))

main :: IO ()
main = do
  print (give "four" len, give "abc" arg)
  putStrLn (give "ab" bound)
  print (give (20 :: Int) nested)
  putStrLn (give [1, 2 :: Int] inList)
  putStrLn (give (Just (3 :: Int)) inMaybe)
  putStrLn (give (7 :: Int) (both 'x'))
  print (give (10 :: Int) (add [1, 2, 3]))
