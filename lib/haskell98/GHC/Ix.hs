-- GHC.Ix (base): the Ix class, with its method for an index known to be in
-- range, and GHC's unchecked size.
module GHC.Ix (Ix(range, index, inRange, rangeSize, unsafeIndex), unsafeRangeSize) where

import PreludeCore (Ix(range, index, inRange, rangeSize, unsafeIndex))

unsafeRangeSize :: Ix a => (a, a) -> Int
unsafeRangeSize = rangeSize
