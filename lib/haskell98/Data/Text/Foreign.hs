-- Data.Text.Foreign (text): Text and memory.  A Text here is a packed
-- string and not UTF-8 in memory, so these copy.
module Data.Text.Foreign (
    I8, fromPtr, fromPtr0, useAsPtr, asForeignPtr, withCString,
    withCStringLen, peekCStringLen, unsafeCopyToPtr, lengthWord8,
    takeWord8, dropWord8
  ) where

import Data.Text (Text)
import Data.Text.Encoding (encodeUtf8, decodeUtf8)
import Data.Text.Unsafe (lengthWord8, takeWord8, dropWord8)
import qualified Data.ByteString as B
import Data.Word (Word8)
import Foreign.C.String (CString, CStringLen)
import Foreign.ForeignPtr (ForeignPtr, mallocForeignPtrArray, withForeignPtr)
import Foreign.Marshal.Utils (copyBytes)
import Foreign.Ptr (Ptr, castPtr)

-- | A number of bytes of UTF-8.
newtype I8 = I8 Int
  deriving newtype (Bounded, Enum, Eq, Integral, Num, Ord, Read, Real, Show)

fromPtr :: Ptr Word8 -> I8 -> IO Text
fromPtr p (I8 n) = fmap decodeUtf8 (B.packCStringLen (castPtr p, n))

fromPtr0 :: Ptr Word8 -> IO Text
fromPtr0 p = fmap decodeUtf8 (B.packCString (castPtr p))

useAsPtr :: Text -> (Ptr Word8 -> I8 -> IO a) -> IO a
useAsPtr t f = B.useAsCStringLen (encodeUtf8 t) (\(p, n) -> f (castPtr p) (I8 n))

unsafeCopyToPtr :: Text -> Ptr Word8 -> IO ()
unsafeCopyToPtr t q = useAsPtr t (\p (I8 n) -> copyBytes q p n)

asForeignPtr :: Text -> IO (ForeignPtr Word8, I8)
asForeignPtr t = do
  let n = lengthWord8 t
  fp <- mallocForeignPtrArray n
  withForeignPtr fp (unsafeCopyToPtr t)
  return (fp, I8 n)

withCString :: Text -> (CString -> IO a) -> IO a
withCString t = B.useAsCString (encodeUtf8 t)

withCStringLen :: Text -> (CStringLen -> IO a) -> IO a
withCStringLen t = B.useAsCStringLen (encodeUtf8 t)

peekCStringLen :: CStringLen -> IO Text
peekCStringLen p = fmap decodeUtf8 (B.packCStringLen p)
