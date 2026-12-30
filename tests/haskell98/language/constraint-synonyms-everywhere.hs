-- a constraint synonym in a polymorphic argument and in constructors
{-# LANGUAGE ConstraintKinds, RankNTypes, TypeFamilies, ExistentialQuantification, GADTs #-}
module Main where
type Ctx t = (Show t, Eq t)
run :: (forall t . Ctx t => t -> Int) -> Int
run g = g 'c' + g True
data S = forall a. Ctx a => S a
data G a where G :: Ctx a => a -> G a
f (S a) = (a == a, show a)
main = do
  print (run (\x -> length (show x) + if x == x then 1 else 0))
  print (f (S 'x'))
  case G 'x' of G x -> print x
