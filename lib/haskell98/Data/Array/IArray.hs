-- Data.Array.IArray (array): the IArray class of immutable arrays, with
-- Array (and UArray, which is Array here) as its instance; the functions
-- not in the class are defined over it, as the array package does.
module Data.Array.IArray (
    IArray(bounds, (!), array, listArray, elems), Array, UArray,
    Ix(range, index, inRange, rangeSize),
    indices, assocs, (//), accum, accumArray, amap, ixmap,
    (!?)
  ) where

import Data.Array (Array)
import Ix (Ix(range, index, inRange, rangeSize))
import Data.Array.Base (UArray)
import DataArrayIArrayBase
