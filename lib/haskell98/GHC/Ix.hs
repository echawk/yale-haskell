-- GHC.Ix (base): the Ix class, with its methods for an index known to be in
-- range, and the error for one that is not.
module GHC.Ix (
    Ix(range, index, inRange, rangeSize, unsafeIndex, unsafeRangeSize), indexError
  ) where

import PreludeCore (Ix(range, index, inRange, rangeSize, unsafeIndex, unsafeRangeSize))

indexError :: Show a => (a, a) -> a -> String -> b
indexError rng i tp
  = error (showString "Ix{" . showString tp . showString "}.index: Index " .
           showParen True (showsPrec 0 i) .
           showString " out of range " $
           showParen True (showsPrec 0 rng) "")
