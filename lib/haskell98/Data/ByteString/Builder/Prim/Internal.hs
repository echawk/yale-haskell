-- Data.ByteString.Builder.Prim.Internal (bytestring): a primitive's size
-- or bound, and running it at a pointer.
module Data.ByteString.Builder.Prim.Internal (
    FixedPrim, BoundedPrim, size, sizeBound, runF, runB,
    fixedPrim, boundedPrim, boudedPrim, toB, liftFixedToBounded, emptyF, emptyB
  ) where

import qualified Data.ByteString as S
import Data.ByteString.Builder (Builder, byteString, toLazyByteString)
import Data.ByteString.Builder.Prim
import qualified Data.ByteString.Lazy as L
import Data.Word (Word8)
import Foreign.Ptr (Ptr, plusPtr, minusPtr)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Marshal.Array (pokeArray, peekArray)
import System.IO.Unsafe (unsafePerformIO)

size :: FixedPrim a -> Int
size (FixedPrim n _) = n

sizeBound :: BoundedPrim a -> Int
sizeBound (BoundedPrim n _) = n

runF :: FixedPrim a -> a -> Ptr Word8 -> IO ()
runF (FixedPrim _ e) a p = pokeArray p (bytes (e a))

runB :: BoundedPrim a -> a -> Ptr Word8 -> IO (Ptr Word8)
runB (BoundedPrim _ e) a p = do
  let ws = bytes (e a)
  pokeArray p ws
  return (p `plusPtr` length ws)

bytes :: Builder -> [Word8]
bytes = L.unpack . toLazyByteString

toB :: FixedPrim a -> BoundedPrim a
toB = liftFixedToBounded

-- A primitive from its poke: run once per value on a scratch buffer.
fixedPrim :: Int -> (a -> Ptr Word8 -> IO ()) -> FixedPrim a
fixedPrim n io = FixedPrim n (\a -> unsafePerformIO (scratch n (\p -> do
  io a p; written p n)))

-- (bytestring's misspelt name for it, deprecated; double-conversion's)
boudedPrim :: Int -> (a -> Ptr Word8 -> IO (Ptr Word8)) -> BoundedPrim a
boudedPrim = boundedPrim

boundedPrim :: Int -> (a -> Ptr Word8 -> IO (Ptr Word8)) -> BoundedPrim a
boundedPrim n io = BoundedPrim n (\a -> unsafePerformIO (scratch n (\p -> do
  q <- io a p; written p (q `minusPtr` p))))

written :: Ptr Word8 -> Int -> IO Builder
written p n = fmap (byteString . S.pack) (peekArray n p)

scratch :: Int -> (Ptr Word8 -> IO b) -> IO b
scratch n = allocaBytes (max 1 n)
