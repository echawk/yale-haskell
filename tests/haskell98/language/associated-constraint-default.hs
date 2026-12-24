-- An associated constraint's default, ().
{-# LANGUAGE ConstraintKinds, TypeFamilies #-}
module Main where
import Data.Kind
import qualified Data.Set as S
class Fun f where
  type C f a :: Constraint
  type C f a = ()
  fm :: (C f a, C f b) => (a -> b) -> f a -> f b
instance Fun S.Set where
  type C S.Set a = Ord a
  fm = S.map
instance Fun [] where
  fm = map
instance Fun Maybe where
  type C Maybe a = (Show a, Eq a)
  fm f (Just x) = let y = f x in if y == y && show y == show y then Just y else Nothing
  fm _ Nothing = Nothing
main :: IO ()
main = do
  print (fm (+1) [1,2,3 :: Int])
  print (fm (`div` 2) (S.fromList [1,2,3 :: Int]))
  print (fm not (Just True))
