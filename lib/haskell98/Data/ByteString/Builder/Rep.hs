-- The Builder of Data.ByteString.Builder (bytestring), apart so that the
-- modules under it can use what that one doesn't export: what a program
-- writes goes into a buffer; a full one becomes a chunk of the lazy
-- ByteString, and the rest is written when it is wanted.
module Data.ByteString.Builder.Rep (
    Builder(Builder), Step, write, flushed, flush, toLazyByteString
  ) where

import PreludeModern (Semigroup((<>)), Monoid(mempty, mconcat))
import Data.ByteString.Rep
import qualified Data.ByteString.Lazy.Internal as L
import Data.Text.Rep (Text(Text))
import System.IO.Unsafe (unsafeInterleaveIO, unsafePerformIO)
import TextPrims

-- | What is written, given what is written after it.
newtype Builder = Builder (Step -> Step)

-- | Fills the buffer, and gives its bytes and all that follow.
type Step = Buffer -> IO L.ByteString

instance Semigroup Builder where
  Builder f <> Builder g = Builder (\next -> f (g next))
instance Monoid Builder where
  mempty = Builder (\next -> next)
instance Show Builder where
  show b = show (toLazyByteString b)

-- | A builder from what writes to a buffer if there is room.
write :: (Buffer -> IO Bool) -> Builder
write put = Builder (\next buffer -> do
  done <- put buffer
  if done then next buffer else flushed buffer (\b -> put b >> next b))

-- | The buffer's bytes as a chunk, and the step for the rest.
flushed :: Buffer -> Step -> IO L.ByteString
flushed buffer next = do
  bytes <- primBufferTake buffer L.defaultChunkSize
  rest <- unsafeInterleaveIO (next buffer)
  return (L.chunk (BS (Text bytes)) rest)

-- | What is written so far is a chunk, or nothing if that is none
-- (Data.ByteString.Builder.Extra).
flush :: Builder
flush = Builder (\next buffer -> flushed buffer next)

toLazyByteString :: Builder -> L.ByteString
toLazyByteString (Builder f) = unsafePerformIO (primBufferNew L.smallChunkSize >>= f finish)
  where finish buffer = do
          bytes <- primBufferTake buffer 0
          return (L.chunk (BS (Text bytes)) L.Empty)
