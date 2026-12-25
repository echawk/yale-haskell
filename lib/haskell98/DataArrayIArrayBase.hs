-- The IArray class of immutable arrays (array's Data.Array.Base, which
-- Data.Array.Base and Data.Array.IArray re-export), with Array (and
-- UArray, which is Array here) as its instance.  numElements and unsafeAt
-- are methods, as in the array package.
module DataArrayIArrayBase (
    IArray(..), indices, assocs, (//), accum, accumArray, amap, ixmap, (!?)
  ) where

import qualified Data.Array as A
import Data.Array (Array)
import Ix (Ix(range, inRange, rangeSize))
import BasePrims (primUnsafePerformIO, primReadMutArr, primArrayToMutArr)

infixl 9 !

class IArray a e where
  bounds      :: Ix i => a i e -> (i, i)
  (!)         :: Ix i => a i e -> i -> e
  array       :: Ix i => (i, i) -> [(i, e)] -> a i e
  listArray   :: Ix i => (i, i) -> [e] -> a i e
  elems       :: Ix i => a i e -> [e]
  numElements :: Ix i => a i e -> Int
  -- the element at an offset (0 .. numElements - 1)
  unsafeAt    :: Ix i => a i e -> Int -> e

  numElements arr = rangeSize (bounds arr)
  unsafeAt arr k = elems arr !! k

instance IArray Array e where
  bounds = A.bounds
  (!) = (A.!)
  array = A.array
  listArray = A.listArray
  elems = A.elems
  numElements arr = rangeSize (A.bounds arr)
  unsafeAt arr k = primUnsafePerformIO (primReadMutArr (primArrayToMutArr arr) k)

-- the functions not in the class
infixl 9 //

indices :: (IArray a e, Ix i) => a i e -> [i]
indices arr = range (bounds arr)

assocs :: (IArray a e, Ix i) => a i e -> [(i, e)]
assocs arr = [(i, arr ! i) | i <- indices arr]

(//) :: (IArray a e, Ix i) => a i e -> [(i, e)] -> a i e
arr // ies = array (bounds arr) (assocs arr ++ ies)

accum :: (IArray a e, Ix i) => (e -> e' -> e) -> a i e -> [(i, e')] -> a i e
accum f arr ies = listArray (bounds arr)
  (A.elems (A.accum f (A.listArray (bounds arr) (elems arr)) ies))

accumArray :: (IArray a e, Ix i) => (e -> e' -> e) -> e -> (i, i) -> [(i, e')] -> a i e
accumArray f z b ies = listArray b (A.elems (A.accumArray f z b ies))

amap :: (IArray a e', IArray a e, Ix i) => (e' -> e) -> a i e' -> a i e
amap f arr = listArray (bounds arr) (map f (elems arr))

ixmap :: (IArray a e, Ix i, Ix j) => (i, i) -> (i -> j) -> a j e -> a i e
ixmap b f arr = listArray b [arr ! f i | i <- range b]

(!?) :: (IArray a e, Ix i) => a i e -> i -> Maybe e
arr !? i = if inRange (bounds arr) i then Just (arr ! i) else Nothing
