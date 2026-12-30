{-# LANGUAGE ConstraintKinds, DataKinds, GADTs #-}
-- A class passed as an argument: what a match on its dictionary gives.
module Main where
import Data.Kind
data Dict c a where Dict :: c a => Dict c a

-- the class itself, a superclass of it, and at the result's type
g :: Dict Show a -> a -> String
g Dict = show
less :: Dict Ord a -> a -> a -> Bool
less Dict = (<)
same :: forall a. Dict Ord a -> a -> Bool
same d x = case d of Dict -> x == x
nothing :: forall a. Dict Show a -> String
nothing Dict = showList ([] :: [a]) []
-- Functor and Applicative of a Monad
bump :: Dict Monad f -> f Int -> f Int
bump Dict a = do { x <- a; pure (x + 1) }
twice :: Dict Monad f -> f a -> f (a, a)
twice Dict a = (,) <$> a <*> a
-- any class
data Some c = forall a. Some (Dict c a) a
use :: (forall a. Dict c a -> a -> r) -> [Some c] -> [r]
use f xs = [f d x | Some d x <- xs]

main :: IO ()
main = do
  putStrLn (g Dict 'x')
  print (less Dict 1 2, same Dict "s")
  putStrLn (nothing (Dict :: Dict Show Char) ++ nothing (Dict :: Dict Show Int))
  print (bump Dict [1, 2], twice Dict (Just 'a'))
  print (use g [Some Dict 1, Some Dict "two", Some Dict (Just 3.5)])
