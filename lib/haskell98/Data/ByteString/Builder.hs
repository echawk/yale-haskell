-- Data.ByteString.Builder (bytestring): what a program writes goes into a
-- buffer; a full one becomes a chunk of the lazy ByteString, and the rest is
-- written when it is wanted.
module Data.ByteString.Builder (
    Builder, toLazyByteString, hPutBuilder, byteString, lazyByteString,
    char7, string7, char8, string8, charUtf8, stringUtf8, intDec,
    integerDec, int8Dec, int16Dec, int32Dec, int64Dec, wordDec, word8Dec,
    doubleDec, floatDec, word8, int8, wordHex, word8Hex, word16Hex,
    word32Hex, word64Hex, shortByteString,
    word16Dec, word32Dec, word64Dec, int16BE, int16LE, int32BE, int32LE,
    floatBE, floatLE, doubleBE, doubleLE, floatHost, doubleHost,
    int64BE, int64LE, word16BE, word16LE, word32BE, word32LE, word64BE,
    writeFile, byteStringHex, lazyByteStringHex,
    -- Data.ByteString.Builder.RealFloat
    FloatFormat, formatFloat, formatDouble, generic, scientific, standard,
    standardDefaultPrecision,
    word64LE, floatHexFixed, doubleHexFixed, word8HexFixed, word16HexFixed, word32HexFixed,
    word64HexFixed, int8HexFixed, int16HexFixed, int32HexFixed, int64HexFixed
  ) where

import Prelude hiding (writeFile)
import Data.ByteString.Short (ShortByteString, fromShort)
import PreludeModern (Semigroup((<>)), Monoid(mempty, mconcat))
import Data.ByteString.Builder.Rep
import Data.ByteString.Rep
import qualified Data.ByteString.Lazy.Internal as L
import Data.Word
import Data.Int
import Numeric (showEFloat, showFFloat)
import System.IO (Handle, IOMode(..), withBinaryFile)
import qualified Data.ByteString as S
import Data.String (IsString(fromString))
import Data.Text.Rep (Text(Text))
import System.IO.Unsafe (unsafeInterleaveIO, unsafePerformIO)
import TextPrims
import GHC.Float (castFloatToWord32, castDoubleToWord64)

hPutBuilder :: Handle -> Builder -> IO ()
hPutBuilder h b = L.foldrChunks (\c r -> S.hPut h c >> r) (return ()) (toLazyByteString b)

writeFile :: FilePath -> Builder -> IO ()
writeFile f b = withBinaryFile f WriteMode (\h -> hPutBuilder h b)

-- | Characters that are bytes.
str :: String -> Builder
str s = Builder (\next -> foldr (\c rest -> putting (\b -> primBufferPut b c) rest) next s)
  where putting put next buffer = do
          done <- put buffer
          if done then next buffer else flushed buffer (\b -> put b >> next b)

byteString :: ByteString -> Builder
byteString bytes@(BS (Text t))
  | n > 2 * L.smallChunkSize = Builder (\next buffer -> flushed buffer (\b -> do
      rest <- unsafeInterleaveIO (next b)
      return (L.Chunk bytes rest)))
  | otherwise = Builder (\next ->
      let go k buffer = do
            k' <- primBufferPutText buffer t k
            if k' >= n then next buffer else flushed buffer (go k')
      in go 0)
  where n = S.length bytes

lazyByteString :: L.ByteString -> Builder
lazyByteString = L.foldrChunks (\c rest -> byteString c <> rest) mempty

-- | Each byte as two hexadecimal digits.
byteStringHex :: ByteString -> Builder
byteStringHex = mconcat . map word8HexFixed . S.unpack

lazyByteStringHex :: L.ByteString -> Builder
lazyByteStringHex = mconcat . map word8HexFixed . L.unpackBytes

char7, char8, charUtf8 :: Char -> Builder
char7 c = byte (toEnum (fromEnum c `mod` 128))
char8 c = byte (toEnum (fromEnum c `mod` 256))
charUtf8 c = write (\b -> primBufferPutUtf8 b c)

byte :: Char -> Builder
byte c = write (\b -> primBufferPut b c)

decimal :: Integral a => a -> Builder
decimal n = write (\b -> primBufferPutDecimal b (toInteger n))

hexadecimal :: Integral a => Int -> a -> Builder
hexadecimal digits n = write (\b -> primBufferPutHex b digits (toInteger n))

bigEndian, littleEndian :: Integral a => Int -> a -> Builder
bigEndian size n = write (\b -> primBufferPutBE b size (toInteger n))
littleEndian size n = write (\b -> primBufferPutLE b size (toInteger n))

string7, string8, stringUtf8 :: String -> Builder
string7 = mconcat . map char7
string8 = mconcat . map char8
stringUtf8 = mconcat . map charUtf8

intDec :: Int -> Builder
intDec = decimal
integerDec :: Integer -> Builder
integerDec n | abs n < 10 ^ (100 :: Int) = decimal n
             | otherwise = byteString (bsFromString (show n))
int8Dec :: Int8 -> Builder
int8Dec = decimal
int16Dec :: Int16 -> Builder
int16Dec = decimal
int32Dec :: Int32 -> Builder
int32Dec = decimal
int64Dec :: Int64 -> Builder
int64Dec = decimal
wordDec :: Word -> Builder
wordDec = decimal
word8Dec :: Word8 -> Builder
word8Dec = decimal
doubleDec :: Double -> Builder
doubleDec d = str (show d)
floatDec :: Float -> Builder
floatDec d = str (show d)

word8 :: Word8 -> Builder
word8 w = byte (w2c w)
int8 :: Int8 -> Builder
int8 i = byte (toEnum (fromIntegral i `mod` 256))

wordHex :: Word -> Builder
wordHex = hexadecimal 0
word8Hex :: Word8 -> Builder
word8Hex = hexadecimal 0
word16Hex :: Word16 -> Builder
word16Hex = hexadecimal 0
word32Hex :: Word32 -> Builder
word32Hex = hexadecimal 0
word64Hex :: Word64 -> Builder
word64Hex = hexadecimal 0

shortByteString :: ShortByteString -> Builder
shortByteString = byteString . fromShort

word16Dec :: Word16 -> Builder
word16Dec = decimal
word32Dec :: Word32 -> Builder
word32Dec = decimal
word64Dec :: Word64 -> Builder
word64Dec = decimal

int16BE, int16LE :: Int16 -> Builder
int16BE = bigEndian 2
int16LE = littleEndian 2
int32BE, int32LE :: Int32 -> Builder
int32BE = bigEndian 4
int32LE = littleEndian 4
int64BE, int64LE :: Int64 -> Builder
int64BE = bigEndian 8
int64LE = littleEndian 8
word16BE, word16LE :: Word16 -> Builder
word16BE = bigEndian 2
word16LE = littleEndian 2
word32BE, word32LE :: Word32 -> Builder
word32BE = bigEndian 4
word32LE = littleEndian 4
word64BE, word64LE :: Word64 -> Builder
word64BE = bigEndian 8
word64LE = littleEndian 8

-- IEEE 754 bits (GHC.Float's casts)
floatBE, floatLE, floatHost :: Float -> Builder
floatBE = word32BE . castFloatToWord32
floatLE = word32LE . castFloatToWord32
floatHost = floatLE
doubleBE, doubleLE, doubleHost :: Double -> Builder
doubleBE = word64BE . castDoubleToWord64
doubleLE = word64LE . castDoubleToWord64
doubleHost = doubleLE

-- lowercase hexadecimal, all the digits
word8HexFixed :: Word8 -> Builder
word8HexFixed = hexadecimal 2
word16HexFixed :: Word16 -> Builder
word16HexFixed = hexadecimal 4
word32HexFixed :: Word32 -> Builder
word32HexFixed = hexadecimal 8
word64HexFixed :: Word64 -> Builder
word64HexFixed = hexadecimal 16
int8HexFixed :: Int8 -> Builder
int8HexFixed = hexadecimal 2
int16HexFixed :: Int16 -> Builder
int16HexFixed = hexadecimal 4
int32HexFixed :: Int32 -> Builder
int32HexFixed = hexadecimal 8
int64HexFixed :: Int64 -> Builder
int64HexFixed = hexadecimal 16

-- | The IEEE bits (as castDoubleToWord64).
doubleHexFixed :: Double -> Builder
doubleHexFixed = word64HexFixed . castDoubleToWord64

floatHexFixed :: Float -> Builder
floatHexFixed = word32HexFixed . castFloatToWord32

-- | How a floating-point number is written: as show does, in scientific
-- notation, or in decimals (all of them, or so many).
data FloatFormat = Generic | Scientific | Standard (Maybe Int)

generic, scientific, standardDefaultPrecision :: FloatFormat
generic = Generic
scientific = Scientific
standardDefaultPrecision = Standard Nothing

standard :: Int -> FloatFormat
standard = Standard . Just

formatFloat :: FloatFormat -> Float -> Builder
formatFloat = formatReal

formatDouble :: FloatFormat -> Double -> Builder
formatDouble = formatReal

formatReal :: RealFloat a => FloatFormat -> a -> Builder
formatReal fmt x = str (case fmt of
  Generic -> show x
  Scientific -> showEFloat Nothing x ""
  Standard p -> showFFloat p x "")

-- | As bytestring's: the String's UTF-8.
instance IsString Builder where
  fromString = stringUtf8
