-- then group twice, and let after then
{-# LANGUAGE TransformListComp #-}
module Main where
import GHC.Exts
import Data.List
foo :: [[[Int]]]
foo = [ x | x <- [1..3], then group using inits, then group using inits ]
main = print foo >> print bar
bar = [ (the d, length n, y) | (n, d) <- [("a", 1), ("b", 2), ("c", 1)], let y = 7, then group by d using groupWith, then take 1, let z = y ]
