-- The ByteString type of Data.ByteString and its friends (bytestring):
-- a packed string of Chars 0..255, one per byte (a Data.Text.Rep Text,
-- so the Text primitives serve both).  Lazy and strict ByteStrings are
-- the same type here (fromStrict and toStrict are id).  Not the real
-- Data.ByteString.Internal, whose pointers do not exist here (that
-- module shows these as bytestring's: Data/ByteString/Internal.hs).
module Data.ByteString.Rep (
    ByteString(BS), unBS, bsFromString, packChars, packSome, unpackBytes, c2w, w2c,
    packCString, packCStringLen, useAsCString, useAsCStringLen, toMemory
  ) where

import PreludeModern (Semigroup((<>)), Monoid(mempty))
import Data.String (IsString(fromString))
import Data.Word (Word8)
import qualified Data.Text as T
import Data.Text.Rep (Text(..))
import TextPrims (primBytesPackSome)
import Unsafe.Coerce (unsafeCoerce)
import ControlDeepSeqBase (NFData(rnf))
import Foreign.C.String (CString, CStringLen)
import Foreign.Ptr (Ptr)
import Foreign.Storable (pokeByteOff)
import Foreign.Marshal.Alloc (allocaBytes)
import ForeignPrims (primBytesAt, primBytesToMemory, primCStringBytes)

newtype ByteString = BS Text

-- the bytes as Chars
unBS :: ByteString -> String
unBS (BS t) = T.unpack t

-- Chars already 0..255
bsFromString :: String -> ByteString
bsFromString s = BS (T.pack s)

instance Eq ByteString where
  BS a == BS b = a == b
instance Ord ByteString where
  compare (BS a) (BS b) = compare a b
instance Show ByteString where
  showsPrec p (BS t) = showsPrec p t
instance Read ByteString where
  readsPrec p s = [(packChars x, r) | (x, r) <- readsPrec p s]
instance Semigroup ByteString where
  BS a <> BS b = BS (T.append a b)
instance Monoid ByteString where
  mempty = BS T.empty
instance IsString ByteString where
  fromString = packChars

-- truncated to bytes, as Char8.pack does
packChars :: String -> ByteString
packChars s = packSome maxBound (unsafeCoerce s)

-- The first n bytes of a list, or all of it if it is shorter.  A Word8 is
-- its number and a Char its code, so a list of either is a list of the other.
packSome :: Int -> [Word8] -> ByteString
packSome n ws = BS (Text (primBytesPackSome n (unsafeCoerce ws)))

unpackBytes :: ByteString -> [Word8]
unpackBytes (BS t) = unsafeCoerce (T.unpack t)

c2w :: Char -> Word8
c2w = fromIntegral . fromEnum

w2c :: Word8 -> Char
w2c = toEnum . fromIntegral

instance NFData ByteString where
  rnf b = b `seq` ()

-- C strings (bytestring's): copies of the bytes (here for Data.ByteString
-- and Data.ByteString.Char8 both)
packCString :: CString -> IO ByteString
packCString p = fmap (\b -> BS (Text b)) (primCStringBytes p)

packCStringLen :: CStringLen -> IO ByteString
packCStringLen (p, n) = fmap (\b -> BS (Text b)) (primBytesAt p n)

useAsCString :: ByteString -> (CString -> IO a) -> IO a
useAsCString bs@(BS (Text b)) k =
  allocaBytes (n + 1) (\p -> primBytesToMemory b p >> pokeByteOff p n (0 :: Word8) >> k p)
  where n = bytesLength bs

useAsCStringLen :: ByteString -> (CStringLen -> IO a) -> IO a
useAsCStringLen bs@(BS (Text b)) k =
  allocaBytes (max 1 n) (\p -> primBytesToMemory b p >> k (p, n))
  where n = bytesLength bs

bytesLength :: ByteString -> Int
bytesLength (BS t) = T.length t

-- its bytes, from an address on
toMemory :: ByteString -> Ptr Word8 -> IO ()
toMemory (BS (Text b)) = primBytesToMemory b
