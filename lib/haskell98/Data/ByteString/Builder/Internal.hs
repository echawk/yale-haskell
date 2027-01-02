-- Data.ByteString.Builder.Internal (bytestring): a Builder from a function
-- that fills buffers in memory (builder, BuildStep, BufferRange).  Yale
-- Haskell's Builder writes to a buffer of its own kind, which has no address,
-- so a build step is run with memory for it alone, and what it wrote is taken
-- from there.
module Data.ByteString.Builder.Internal (
    Builder, flush, toLazyByteStringWith, AllocationStrategy,
    safeStrategy, untrimmedStrategy, smallChunkSize, defaultChunkSize,
    BufferRange(..), BuildSignal, BuildStep, builder, done, bufferFull, insertChunk,
    fillWithBuildStep, finalBuildStep, runBuilder, runBuilderWith, empty, append,
    byteStringCopy, byteStringInsert, byteStringThreshold, maximalCopySize,
    shortByteString, byteString, lazyByteString,
    lazyByteStringCopy, lazyByteStringInsert, lazyByteStringThreshold, ensureFree
  ) where

import Data.ByteString (ByteString)
import qualified Data.ByteString as S
import qualified Data.ByteString.Lazy as L
import Data.ByteString.Builder
import Data.ByteString.Builder.Extra (AllocationStrategy, defaultChunkSize, flush, safeStrategy, smallChunkSize,
                                      toLazyByteStringWith, untrimmedStrategy)
import Data.ByteString.Rep (packCStringLen, toMemory)
import Data.Word (Word8)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Ptr (Ptr, castPtr, minusPtr, plusPtr)
import PreludeModern (Monoid(mempty), Semigroup((<>)))
import System.IO.Unsafe (unsafePerformIO)

-- | The free bytes of a buffer: the first, and the one after the last.
data BufferRange = BufferRange !(Ptr Word8) !(Ptr Word8)

data BuildSignal a
  = Done !(Ptr Word8) a
  | BufferFull !Int !(Ptr Word8) (BuildStep a)
  | InsertChunk !(Ptr Word8) ByteString (BuildStep a)

type BuildStep a = BufferRange -> IO (BuildSignal a)

-- | The first free byte, and the step's result.
done :: Ptr Word8 -> a -> BuildSignal a
done = Done

-- | How much room the next step needs, and the first free byte.
bufferFull :: Int -> Ptr Word8 -> (BufferRange -> IO (BuildSignal a)) -> BuildSignal a
bufferFull = BufferFull

insertChunk :: Ptr Word8 -> ByteString -> (BufferRange -> IO (BuildSignal a)) -> BuildSignal a
insertChunk = InsertChunk

fillWithBuildStep :: BuildStep a -> (Ptr Word8 -> a -> IO b)
                  -> (Ptr Word8 -> Int -> BuildStep a -> IO b)
                  -> (Ptr Word8 -> ByteString -> BuildStep a -> IO b) -> BufferRange -> IO b
fillWithBuildStep step onDone onFull onChunk range = do
  signal <- step range
  case signal of
    Done p x -> onDone p x
    BufferFull n p next -> onFull p n next
    InsertChunk p bytes next -> onChunk p bytes next

finalBuildStep :: BuildStep ()
finalBuildStep (BufferRange p _) = return (Done p ())

builder :: (forall r. BuildStep r -> BuildStep r) -> Builder
builder f = lazyPieces (unsafePerformIO (fill bufferSize (f finalBuildStep)))
  where
    bufferSize = 256
    fill size step = allocaBytes size (\start -> do
      signal <- step (BufferRange start (start `plusPtr` size))
      let written p = packCStringLen (castPtr start, p `minusPtr` start)
      case signal of
        Done p _ -> fmap (: []) (written p)
        BufferFull n p next -> do
          piece <- written p
          rest <- fill (max n (2 * size)) next
          return (piece : rest)
        InsertChunk p bytes next -> do
          piece <- written p
          rest <- fill size next
          return (piece : bytes : rest))
    lazyPieces = foldr (\piece rest -> byteString piece <> rest) mempty

-- | The builder's bytes, and then the step.
runBuilderWith :: Builder -> BuildStep a -> BuildStep a
runBuilderWith b next = go (L.toStrict (toLazyByteString b))
  where
    go bytes (BufferRange p end) = do
      let (now, later) = S.splitAt (end `minusPtr` p) bytes
          free = p `plusPtr` S.length now
      toMemory now p
      if S.null later then next (BufferRange free end) else return (BufferFull 1 free (go later))

runBuilder :: Builder -> BuildStep ()
runBuilder b = runBuilderWith b finalBuildStep

empty :: Builder
empty = mempty

append :: Builder -> Builder -> Builder
append = (<>)

ensureFree :: Int -> Builder
ensureFree _ = mempty

-- | There is no difference between these here.
byteStringCopy, byteStringInsert :: ByteString -> Builder
byteStringCopy = byteString
byteStringInsert = byteString

byteStringThreshold :: Int -> ByteString -> Builder
byteStringThreshold _ = byteString

lazyByteStringCopy, lazyByteStringInsert :: L.ByteString -> Builder
lazyByteStringCopy = lazyByteString
lazyByteStringInsert = lazyByteString

lazyByteStringThreshold :: Int -> L.ByteString -> Builder
lazyByteStringThreshold _ = lazyByteString

maximalCopySize :: Int
maximalCopySize = 2 * smallChunkSize
