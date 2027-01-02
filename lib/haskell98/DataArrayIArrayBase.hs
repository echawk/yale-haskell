-- The IArray class of immutable arrays (array's Data.Array.Base, which
-- Data.Array.Base and Data.Array.IArray re-export), with its instances:
-- Array, and UArray, the unboxed (element-strict) array.
--
-- The class has the methods the array package's has, so that a program's
-- own instance (over Data.Array.Base) needs no other, and as methods too
-- the functions that are faster over an Array's vector.
module DataArrayIArrayBase (
    IArray(..), indices, assocs, amap, ixmap, (!?), UArray(..), UElt(..), UNone
  ) where

import qualified Data.Array as A
import Data.Array (Array)
import Ix (Ix(range, inRange, index, rangeSize))
import BasePrims
import Data.Int (Int8, Int16, Int32, Int64)
import Data.Word (Word, Word8, Word16, Word32, Word64)
import Foreign.Ptr (Ptr, FunPtr, nullPtr, nullFunPtr)
import Foreign.StablePtr (StablePtr, castPtrToStablePtr)

infixl 9 !
infixl 9 //

class IArray a e where
  bounds      :: Ix i => a i e -> (i, i)
  numElements :: Ix i => a i e -> Int
  -- by offset (0 .. numElements - 1), unchecked
  unsafeArray      :: Ix i => (i, i) -> [(Int, e)] -> a i e
  unsafeAt         :: Ix i => a i e -> Int -> e
  unsafeReplace    :: Ix i => a i e -> [(Int, e)] -> a i e
  unsafeAccum      :: Ix i => (e -> e' -> e) -> a i e -> [(Int, e')] -> a i e
  unsafeAccumArray :: Ix i => (e -> e' -> e) -> e -> (i, i) -> [(Int, e')] -> a i e
  -- functions, in the array package
  (!)         :: Ix i => a i e -> i -> e
  array       :: Ix i => (i, i) -> [(i, e)] -> a i e
  listArray   :: Ix i => (i, i) -> [e] -> a i e
  elems       :: Ix i => a i e -> [e]
  (//)        :: Ix i => a i e -> [(i, e)] -> a i e
  accum       :: Ix i => (e -> e' -> e) -> a i e -> [(i, e')] -> a i e
  accumArray  :: Ix i => (e -> e' -> e) -> e -> (i, i) -> [(i, e')] -> a i e
  -- for freeze and thaw (not exported): from an Array, whose elements are
  -- evaluated already or not, and to one; whether elements are evaluated
  fromArr     :: Ix i => Bool -> Array i e -> a i e
  toArr       :: Ix i => a i e -> Array i e
  strictArr   :: a i e -> Bool

  numElements arr = rangeSize (bounds arr)
  unsafeReplace arr ies = unsafeArray (bounds arr) (zip [0 ..] (elems arr) ++ ies)
  unsafeAccum f arr ies =
    listArray (bounds arr) (A.elems (A.accum f (A.listArray (0, n - 1) (elems arr)) ies))
    where n = numElements arr
  unsafeAccumArray f z b ies =
    listArray b (A.elems (A.accumArray f z (0, rangeSize b - 1) ies))
  arr ! i = unsafeAt arr (index (bounds arr) i)
  array b ies = unsafeArray b [(index b i, e) | (i, e) <- ies]
  listArray b es = unsafeArray b (zip [0 .. rangeSize b - 1] es)
  elems arr = [unsafeAt arr k | k <- [0 .. numElements arr - 1]]
  arr // ies = unsafeReplace arr [(index (bounds arr) i, e) | (i, e) <- ies]
  accum f arr ies = unsafeAccum f arr [(index (bounds arr) i, e) | (i, e) <- ies]
  accumArray f z b ies = unsafeAccumArray f z b [(index b i, e) | (i, e) <- ies]
  fromArr _ arr = listArray (A.bounds arr) (A.elems arr)
  toArr arr = A.listArray (bounds arr) (elems arr)
  strictArr _ = False

instance IArray Array e where
  {-# unsafeAt :: Inline #-}
  {-# bounds :: Inline #-}
  {-# (!) :: Inline #-}
  bounds = A.bounds
  numElements arr = rangeSize (A.bounds arr)
  unsafeArray b ies =
    offsets b (A.array (0, rangeSize b - 1) ies)
  unsafeAt arr k = primUnsafePerformIO (primReadMutArr (primArrayToMutArr arr) k)
  unsafeReplace arr ies = offsets (A.bounds arr) (offsets (0, numElements arr - 1) arr A.// ies)
  unsafeAccum f arr ies =
    offsets (A.bounds arr) (A.accum f (offsets (0, numElements arr - 1) arr) ies)
  unsafeAccumArray f z b ies = offsets b (A.accumArray f z (0, rangeSize b - 1) ies)
  (!) = (A.!)
  array = A.array
  listArray = A.listArray
  elems = A.elems
  (//) = (A.//)
  accum = A.accum
  accumArray = A.accumArray
  fromArr _ arr = arr
  toArr arr = arr

-- The array with other bounds, over the same elements.
offsets :: (i, i) -> Array j e -> Array i e
offsets b arr = primMutArrToArray b (primArrayToMutArr arr)

-- UArray: an Array with its elements evaluated.  One of Bool is a bit
-- vector (primNewUMutArr).
newtype UArray i e = UArray (Array i e)
type role UArray nominal nominal

-- The types an unboxed array can hold, and what an element not given is.
class UElt e where
  uZero :: e

instance UElt Bool where uZero = False
instance UElt Char where uZero = '\0'
instance UElt Int where uZero = 0
instance UElt Int8 where uZero = 0
instance UElt Int16 where uZero = 0
instance UElt Int32 where uZero = 0
instance UElt Int64 where uZero = 0
instance UElt Word where uZero = 0
instance UElt Word8 where uZero = 0
instance UElt Word16 where uZero = 0
instance UElt Word32 where uZero = 0
instance UElt Word64 where uZero = 0
instance UElt Double where uZero = 0
instance UElt Float where uZero = 0
instance UElt (Ptr a) where uZero = nullPtr
instance UElt (FunPtr a) where uZero = nullFunPtr
instance UElt (StablePtr a) where uZero = castPtrToStablePtr nullPtr

-- Overlappable: a program may have an instance at a type of its own.  And
-- with UNone's, IArray UArray e stays as it is for a type variable e, as in
-- GHC, which has an instance for each type, and is not taken for UElt e.
data UNone

instance IArray UArray UNone where
  bounds (UArray arr) = A.bounds arr
  unsafeArray b _ = UArray (A.array b [])
  unsafeAt (UArray arr) k = A.elems arr !! k

instance {-# OVERLAPPABLE #-} UElt e => IArray UArray e where
  {-# unsafeAt :: Inline #-}
  {-# bounds :: Inline #-}
  {-# (!) :: Inline #-}
  bounds (UArray arr) = A.bounds arr
  numElements (UArray arr) = rangeSize (A.bounds arr)
  unsafeArray b ies = uNew b uZero (\v -> uWrite v id ies)
  unsafeAt (UArray arr) k = primUnsafePerformIO (primReadMutArr (primArrayToMutArr arr) k)
  unsafeReplace arr ies = uCopy arr (\v -> uWrite v id ies)
  unsafeAccum f arr ies = uCopy arr (\v -> uAccum v f id ies)
  unsafeAccumArray f z b ies = uNew b z (\v -> uAccum v f id ies)
  UArray arr ! i = arr A.! i
  array b ies = uNew b uZero (\v -> uWrite v (index b) ies)
  listArray b es = uNew b uZero (\v -> uWriteList v (rangeSize b) es)
  elems (UArray arr) = A.elems arr
  arr // ies = uCopy arr (\v -> uWrite v (index (bounds arr)) ies)
  accum f arr ies = uCopy arr (\v -> uAccum v f (index (bounds arr)) ies)
  accumArray f z b ies = uNew b z (\v -> uAccum v f (index b) ies)
  fromArr True arr = UArray arr
  fromArr False arr = listArray (A.bounds arr) (A.elems arr)
  toArr (UArray arr) = arr
  strictArr _ = True

uNew :: Ix i => (i, i) -> e -> (MutArr e -> IO ()) -> UArray i e
uNew b z fill = primUnsafePerformIO
  (primNewUMutArr (rangeSize b) z >>= \v ->
   fill v >> return (UArray (primMutArrToArray b v)))
{-# uNew :: Inline #-}

uCopy :: UArray i e -> (MutArr e -> IO ()) -> UArray i e
uCopy (UArray arr) fill = primUnsafePerformIO
  (primCopyArrayToMutArr arr >>= \v ->
   fill v >> return (UArray (primMutArrToArray (A.bounds arr) v)))
{-# uCopy :: Inline #-}

uWrite :: MutArr e -> (i -> Int) -> [(i, e)] -> IO ()
uWrite v ix ies =
  foldr (\(i, x) next -> x `seq` (primWriteMutArr v (ix i) x >> next)) (return ()) ies
{-# uWrite :: Inline #-}

uAccum :: MutArr e -> (e -> e' -> e) -> (i -> Int) -> [(i, e')] -> IO ()
uAccum v f ix ies =
  foldr (\(i, y) next -> let k = ix i in
           primReadMutArr v k >>= \x -> let x' = f x y in
           x' `seq` (primWriteMutArr v k x' >> next))
        (return ()) ies
{-# uAccum :: Inline #-}

uWriteList :: MutArr e -> Int -> [e] -> IO ()
uWriteList v n es =
  foldr (\x next k -> if k == n then return ()
                        else x `seq` (primWriteMutArr v k x >> next (k + 1)))
        (\_ -> return ()) es 0
{-# uWriteList :: Inline #-}

instance (Ix i, Eq e, IArray UArray e) => Eq (UArray i e) where
  a == b | numElements a == 0 = numElements b == 0
         | otherwise = bounds a == bounds b && elems a == elems b

instance (Ix i, Ord e, IArray UArray e) => Ord (UArray i e) where
  compare a b = compare (assocs a) (assocs b)

instance (Ix i, Show i, Show e, IArray UArray e) => Show (UArray i e) where
  showsPrec p a = showParen (p > 9) (
    showString "array " . shows (bounds a) . showChar ' ' . shows (assocs a))

instance (Ix i, Read i, Read e, IArray UArray e) => Read (UArray i e) where
  readsPrec p = readParen (p > 10)
    (\r -> [(array b as, u) | ("array", s) <- lex r,
                              (b, t) <- readsPrec 11 s,
                              (as, u) <- readsPrec 11 t])

-- the functions not in the class

indices :: (IArray a e, Ix i) => a i e -> [i]
indices arr = range (bounds arr)

assocs :: (IArray a e, Ix i) => a i e -> [(i, e)]
assocs arr = A.assocs (toArr arr)
{-# assocs :: Inline #-}

amap :: (IArray a e', IArray a e, Ix i) => (e' -> e) -> a i e' -> a i e
amap f arr = listArray (bounds arr) (map f (elems arr))

ixmap :: (IArray a e, Ix i, Ix j) => (i, i) -> (i -> j) -> a j e -> a i e
ixmap b f arr = listArray b [arr ! f i | i <- range b]

(!?) :: (IArray a e, Ix i) => a i e -> i -> Maybe e
arr !? i = if inRange (bounds arr) i then Just (arr ! i) else Nothing
