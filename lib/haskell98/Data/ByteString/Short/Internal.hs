{-# LANGUAGE PatternSynonyms, ViewPatterns, MagicHash, UnboxedTuples #-}
-- Data.ByteString.Short.Internal (bytestring 0.11): a ShortByteString
-- shown as a byte array, SBS arr.  ShortByteString holds a ByteString
-- here (Data.ByteString.Short); matching SBS copies the bytes into a new
-- array, building one copies them back.
module Data.ByteString.Short.Internal (
    ShortByteString(SBS), toShort, fromShort, createFromPtr,
    unsafeIndex, length
  ) where

import Prelude hiding (length)
import qualified Prelude as P
import Data.ByteString.Short (ShortByteString(SBS), toShort, fromShort, length)
import Data.ByteString.Rep (packCStringLen)
import qualified Data.ByteString.Unsafe as B
import Data.Word (Word8)
import Foreign.Ptr (Ptr, castPtr)

-- | The LEN bytes at OFF from P.
createFromPtr :: Ptr a -> Int -> IO ShortByteString
createFromPtr p len = fmap toShort (packCStringLen (castPtr p, len))

unsafeIndex :: ShortByteString -> Int -> Word8
unsafeIndex = B.unsafeIndex . fromShort
