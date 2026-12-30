{-# LANGUAGE QuantifiedConstraints, RankNTypes, UndecidableInstances #-}
module Main where

data F f = F (f Int)
instance (forall a. Show a => Show (f a)) => Show (F f) where
  showsPrec d (F x) = showParen (d > 10) (showString "F " . showsPrec 11 x)

main :: IO ()
main = print (F (Just 1), F [2, 3])
