-- A constructor that carries any constraint: a multi-parameter class's, a
-- constraint variable, an implicit parameter.
{-# LANGUAGE ExistentialQuantification, GADTs, ConstraintKinds, ImplicitParams, MultiParamTypeClasses, FunctionalDependencies, FlexibleInstances #-}
module Main where

import Data.Kind (Constraint, Type)

class Convert a b where convert :: a -> b
instance Convert Int String where convert = show
instance Convert Bool String where convert b = if b then "yes" else "no"

data ToString = forall a. Convert a String => ToString a

data Some (c :: Type -> Constraint) where
  Some :: c a => a -> Some c

data Scaled where
  Scaled :: (?scale :: Int) => Int -> Scaled

shout :: Some Show -> String
shout (Some x) = show x ++ "!"

total :: [Some Integral] -> Integer
total xs = sum [toInteger x | Some x <- xs]

value :: Scaled -> Int
value (Scaled n) = n * ?scale

main :: IO ()
main = do
  mapM_ (\(ToString x) -> putStrLn (convert x)) [ToString (3 :: Int), ToString True]
  putStrLn (concatMap shout [Some 'x', Some [1, 2 :: Int]])
  print (total [Some (3 :: Int), Some (4 :: Integer)])
  let ?scale = 10
  let s = Scaled 4
  let ?scale = 1000
  print (value s)
