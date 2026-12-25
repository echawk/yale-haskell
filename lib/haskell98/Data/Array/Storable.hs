-- Data.Array.Storable (array): mutable arrays in the C heap, whose
-- address foreign functions may be given.
module Data.Array.Storable (
    StorableArray, withStorableArray, touchStorableArray,
    module Data.Array.MArray
  ) where

import Data.Array.MArray
import Data.Array.Storable.Internals
