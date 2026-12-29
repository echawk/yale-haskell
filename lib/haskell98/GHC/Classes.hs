-- GHC.Classes (ghc-prim): Eq and Ord, and the operations of their basic
-- instances.
module GHC.Classes (
    Eq(..), Ord(..), eqInt, neInt, gtInt, geInt, ltInt, leInt, compareInt,
    (&&), (||), not, divInt, modInt, divModInt, IP(..)
  ) where

import PreludeModern (IP(..))



eqInt, neInt, gtInt, geInt, ltInt, leInt :: Int -> Int -> Bool
eqInt = (==)
neInt = (/=)
gtInt = (>)
geInt = (>=)
ltInt = (<)
leInt = (<=)

compareInt :: Int -> Int -> Ordering
compareInt = compare

divInt, modInt :: Int -> Int -> Int
divInt = div
modInt = mod

divModInt :: Int -> Int -> (Int, Int)
divModInt = divMod
