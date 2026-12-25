-- Data.Array.Storable.Internals (array): mutable arrays in the C heap,
-- whose address foreign functions may be given.
module Data.Array.Storable.Internals (
    StorableArray(..), withStorableArray, touchStorableArray,
    unsafeForeignPtrToStorableArray
  ) where

import Data.Array.Base
import Foreign.ForeignPtr
import Foreign.Ptr (Ptr)
import Foreign.Storable
import Foreign.Marshal.Array (advancePtr)

-- its bounds, its number of elements and its memory
data StorableArray i e = StorableArray !(i, i) !Int !(ForeignPtr e)

instance Storable e => MArray StorableArray e IO where
  getBounds (StorableArray b _ _) = return b
  getNumElements (StorableArray _ n _) = return n
  newArray b x = do
    a@(StorableArray _ n p) <- newArray_ b
    withForeignPtr p $ \q -> mapM_ (\i -> pokeElemOff q i x) [0 .. n - 1]
    return a
  newArray_ b = do
    let n = rangeSize b
    p <- mallocForeignPtrArray n
    return (StorableArray b n p)
  unsafeNewArray_ = newArray_
  unsafeRead (StorableArray _ _ p) i = withForeignPtr p $ \q -> peekElemOff q i
  unsafeWrite (StorableArray _ _ p) i x = withForeignPtr p $ \q -> pokeElemOff q i x

withStorableArray :: StorableArray i e -> (Ptr e -> IO a) -> IO a
withStorableArray (StorableArray _ _ p) f = withForeignPtr p f

touchStorableArray :: StorableArray i e -> IO ()
touchStorableArray (StorableArray _ _ p) = touchForeignPtr p

unsafeForeignPtrToStorableArray :: Ix i => ForeignPtr e -> (i, i) -> IO (StorableArray i e)
unsafeForeignPtrToStorableArray p b = return (StorableArray b (rangeSize b) p)
