{-# LANGUAGE FlexibleContexts #-}
-- A given constraint that an overlappable instance is for too, wanted in a
-- local binding: the given one answers it, as a closer instance may apply.
module Main where
import CloserInstanceClasses
f :: C L a => L a -> Int
f x = n where n = length (c x)
main = print (f (L [1, 2 :: Int]))
