-- Data.Array.MArray (array)
module Data.Array.MArray (
    MArray(getBounds, newArray, newArray_),
    readArray, writeArray, modifyArray, modifyArray',
    newListArray, newGenArray, getElems, getAssocs, mapArray,
    freeze, thaw, module Data.Ix,
    mapIndices
  ) where

import Data.Array.Base
import Data.Ix
