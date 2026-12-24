-- ConstraintKinds: a constraint as a type's argument, Dict (Show a).
{-# LANGUAGE ConstraintKinds, GADTs, KindSignatures, RankNTypes, TypeOperators, FlexibleContexts, UndecidableInstances, FlexibleInstances, MultiParamTypeClasses, ImplicitParams #-}
module Main where
import Data.Kind (Constraint, Type)
data Dict (c :: Constraint) where
  Dict :: c => Dict c
newtype a :- b = Sub (a => Dict b)
(\\) :: a => (b => r) -> (a :- b) -> r
r \\ Sub d = case d of Dict -> r
infixl 1 \\
showD :: Dict (Show a) -> a -> String
showD Dict x = show x
ordEq :: Ord a :- Eq a
ordEq = Sub Dict
eqVia :: forall a. Ord a => a -> a -> Bool
eqVia x y = (x == y) \\ (ordEq :: Ord a :- Eq a)
class Box f where unBox :: f a -> a
withDict :: Dict c -> (c => r) -> r
withDict Dict r = r
data Some (c :: Type -> Constraint) = forall a. c a => Some a
xs :: [Some Show]
xs = [Some 1, Some "two", Some (Just 'c')]
main :: IO ()
main = do
  putStrLn (showD Dict (3 :: Int))
  print (eqVia 'a' 'a', eqVia 1 2)
  print (withDict (Dict :: Dict (Num Int)) (1 + 2 :: Int))
  mapM_ (\(Some a) -> print a) xs
  print (withDict (Dict :: Dict (Show Int, Eq Int)) (show (5 :: Int) == "5"))
