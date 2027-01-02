-- Data.Array.IArray (array): the IArray class of immutable arrays, with
-- Array and UArray as its instances.
module Data.Array.IArray (
    IArray, (!), bounds, array, listArray, elems, Array,
    Ix(range, index, inRange, rangeSize),
    indices, assocs, (//), accum, accumArray, amap, ixmap,
    (!?)
  ) where

import Data.Array (Array)
import Ix (Ix(range, index, inRange, rangeSize))
import DataArrayIArrayBase
