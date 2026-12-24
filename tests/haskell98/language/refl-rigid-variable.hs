-- Matching on Refl makes a signature's type variable a known type.
{-# LANGUAGE GADTs, TypeOperators #-}
module Main where
import Data.Type.Equality
import Data.Typeable
f :: a :~: Int -> a
f Refl = 0
g :: a :~: Int -> a -> a
g Refl x = x + 1
h :: Maybe (a :~: Int) -> Maybe a
h m = do { Refl <- m; return 3 }
k :: forall x. Typeable x => Maybe x
k = do
  Refl <- eqT @Int @x
  pure 0
k2 :: forall x. Typeable x => x -> String
k2 x = case eqT @x @Int of
  Just Refl -> show (x + 1)
  Nothing -> case eqT @x @Bool of
    Just Refl -> if x then "yes" else "no"
    Nothing -> "?"
main = do
  print (f Refl, g Refl 3, h (Just Refl))
  print (k :: Maybe Int, k :: Maybe Bool)
  putStrLn (k2 (3::Int) ++ k2 True ++ k2 'c')
