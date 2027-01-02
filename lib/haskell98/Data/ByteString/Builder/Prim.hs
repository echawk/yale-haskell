-- Data.ByteString.Builder.Prim (bytestring): primitive encodings, here the
-- builder of a value and how many bytes it writes (a FixedPrim), or at most
-- (a BoundedPrim).
module Data.ByteString.Builder.Prim (
    FixedPrim(..), BoundedPrim(..), Contravariant'(..), Monoidal'(..), (>$<), (>*<),
    emptyF, emptyB, liftFixedToBounded, condB, eitherB,
    primFixed, primBounded, primMapListFixed, primMapListBounded,
    char7, char8, charUtf8, word8, int8, word16BE, word16LE, word32BE,
    word32LE, word64BE, word64LE, word16HexFixed, word32HexFixed,
    word8HexFixed, int16BE, int16LE, int32BE, int32LE, int64BE, int64LE,
    intHost, int16Host, int32Host, int64Host, wordHost, word16Host,
    word32Host, word64Host, primMapByteStringBounded,
    primMapLazyByteStringBounded, primMapByteStringFixed,
    primMapLazyByteStringFixed, primUnfoldrFixed, primUnfoldrBounded,
    word64HexFixed, int8HexFixed, int16HexFixed, int32HexFixed,
    int64HexFixed, floatHexFixed, doubleHexFixed, int8Dec, int16Dec,
    int32Dec, int64Dec, intDec, word8Dec, word16Dec, word32Dec, word64Dec,
    wordDec, word8Hex, word16Hex, word32Hex, word64Hex, wordHex, floatBE,
    floatLE, floatHost, doubleBE, doubleLE, doubleHost
  ) where

import Data.ByteString.Builder (Builder)
import qualified Data.ByteString.Builder as B
import Data.Word (Word, Word8, Word16, Word32, Word64)
import Data.Int (Int8, Int16, Int32, Int64)
import qualified Data.ByteString as S
import qualified Data.ByteString.Lazy as L
import Data.List (unfoldr)
import GHC.Float (castFloatToWord32, castDoubleToWord64)
import PreludeModern (Monoid(mempty), Semigroup((<>)))

data FixedPrim a = FixedPrim Int (a -> Builder)
data BoundedPrim a = BoundedPrim Int (a -> Builder)

-- bytestring's contravariant and monoidal combinators
class Contravariant' p where
  contramapP :: (a -> b) -> p b -> p a
class Monoidal' p where
  pairP :: p a -> p b -> p (a, b)

instance Contravariant' FixedPrim where
  contramapP f (FixedPrim n e) = FixedPrim n (e . f)
instance Contravariant' BoundedPrim where
  contramapP f (BoundedPrim n e) = BoundedPrim n (e . f)
instance Monoidal' FixedPrim where
  pairP (FixedPrim n1 e1) (FixedPrim n2 e2) = FixedPrim (n1 + n2) (\(a, b) -> e1 a <> e2 b)
instance Monoidal' BoundedPrim where
  pairP (BoundedPrim n1 e1) (BoundedPrim n2 e2) = BoundedPrim (n1 + n2) (\(a, b) -> e1 a <> e2 b)

infixl 4 >$<
infixr 5 >*<

(>$<) :: Contravariant' p => (a -> b) -> p b -> p a
(>$<) = contramapP

(>*<) :: Monoidal' p => p a -> p b -> p (a, b)
(>*<) = pairP

emptyF :: FixedPrim a
emptyF = FixedPrim 0 (const mempty)

emptyB :: BoundedPrim a
emptyB = BoundedPrim 0 (const mempty)

liftFixedToBounded :: FixedPrim a -> BoundedPrim a
liftFixedToBounded (FixedPrim n e) = BoundedPrim n e

condB :: (a -> Bool) -> BoundedPrim a -> BoundedPrim a -> BoundedPrim a
condB p (BoundedPrim n t) (BoundedPrim m f) = BoundedPrim (max n m) (\a -> if p a then t a else f a)

eitherB :: BoundedPrim a -> BoundedPrim b -> BoundedPrim (Either a b)
eitherB (BoundedPrim n l) (BoundedPrim m r) = BoundedPrim (max n m) (either l r)

primFixed :: FixedPrim a -> a -> Builder
primFixed (FixedPrim _ e) = e

primBounded :: BoundedPrim a -> a -> Builder
primBounded (BoundedPrim _ e) = e

primMapListFixed :: FixedPrim a -> [a] -> Builder
primMapListFixed (FixedPrim _ e) = foldr (\x rest -> e x <> rest) mempty

primMapListBounded :: BoundedPrim a -> [a] -> Builder
primMapListBounded (BoundedPrim _ e) = foldr (\x rest -> e x <> rest) mempty

char7, char8 :: FixedPrim Char
char7 = FixedPrim 1 B.char7
char8 = FixedPrim 1 B.char8

charUtf8 :: BoundedPrim Char
charUtf8 = BoundedPrim 4 B.charUtf8

word8 :: FixedPrim Word8
word8 = FixedPrim 1 B.word8
int8 :: FixedPrim Int8
int8 = FixedPrim 1 B.int8

word16BE, word16LE :: FixedPrim Word16
word16BE = FixedPrim 2 B.word16BE
word16LE = FixedPrim 2 B.word16LE
word32BE, word32LE :: FixedPrim Word32
word32BE = FixedPrim 4 B.word32BE
word32LE = FixedPrim 4 B.word32LE
word64BE, word64LE :: FixedPrim Word64
word64BE = FixedPrim 8 B.word64BE
word64LE = FixedPrim 8 B.word64LE

int16BE, int16LE :: FixedPrim Int16
int16BE = FixedPrim 2 B.int16BE
int16LE = FixedPrim 2 B.int16LE
int32BE, int32LE :: FixedPrim Int32
int32BE = FixedPrim 4 B.int32BE
int32LE = FixedPrim 4 B.int32LE
int64BE, int64LE :: FixedPrim Int64
int64BE = FixedPrim 8 B.int64BE
int64LE = FixedPrim 8 B.int64LE

word8HexFixed :: FixedPrim Word8
word8HexFixed = FixedPrim 2 B.word8HexFixed
word16HexFixed :: FixedPrim Word16
word16HexFixed = FixedPrim 4 B.word16HexFixed
word32HexFixed :: FixedPrim Word32
word32HexFixed = FixedPrim 8 B.word32HexFixed
word64HexFixed :: FixedPrim Word64
word64HexFixed = FixedPrim 16 B.word64HexFixed

int8HexFixed :: FixedPrim Int8
int8HexFixed = FixedPrim 2 B.int8HexFixed
int16HexFixed :: FixedPrim Int16
int16HexFixed = FixedPrim 4 B.int16HexFixed
int32HexFixed :: FixedPrim Int32
int32HexFixed = FixedPrim 8 B.int32HexFixed
int64HexFixed :: FixedPrim Int64
int64HexFixed = FixedPrim 16 B.int64HexFixed

-- Host byte order: little-endian (x86-64, AArch64); Int and Word are 64 bits.
intHost :: FixedPrim Int
intHost = FixedPrim 8 (B.int64LE . fromIntegral)
int16Host :: FixedPrim Int16
int16Host = int16LE
int32Host :: FixedPrim Int32
int32Host = int32LE
int64Host :: FixedPrim Int64
int64Host = int64LE
wordHost :: FixedPrim Word
wordHost = FixedPrim 8 (B.word64LE . fromIntegral)
word16Host :: FixedPrim Word16
word16Host = word16LE
word32Host :: FixedPrim Word32
word32Host = word32LE
word64Host :: FixedPrim Word64
word64Host = word64LE

primMapByteStringBounded :: BoundedPrim Word8 -> S.ByteString -> Builder
primMapByteStringBounded p = primMapListBounded p . S.unpack

primMapLazyByteStringBounded :: BoundedPrim Word8 -> L.ByteString -> Builder
primMapLazyByteStringBounded p = primMapListBounded p . L.unpack

primMapByteStringFixed :: FixedPrim Word8 -> S.ByteString -> Builder
primMapByteStringFixed p = primMapListFixed p . S.unpack

primMapLazyByteStringFixed :: FixedPrim Word8 -> L.ByteString -> Builder
primMapLazyByteStringFixed p = primMapListFixed p . L.unpack

primUnfoldrFixed :: FixedPrim b -> (a -> Maybe (b, a)) -> a -> Builder
primUnfoldrFixed p f = primMapListFixed p . unfoldr f

primUnfoldrBounded :: BoundedPrim b -> (a -> Maybe (b, a)) -> a -> Builder
primUnfoldrBounded p f = primMapListBounded p . unfoldr f

floatHexFixed :: FixedPrim Float
floatHexFixed = castFloatToWord32 >$< word32HexFixed
doubleHexFixed :: FixedPrim Double
doubleHexFixed = castDoubleToWord64 >$< word64HexFixed

int8Dec :: BoundedPrim Int8
int8Dec = BoundedPrim 4 B.int8Dec

int16Dec :: BoundedPrim Int16
int16Dec = BoundedPrim 6 B.int16Dec

int32Dec :: BoundedPrim Int32
int32Dec = BoundedPrim 11 B.int32Dec

int64Dec :: BoundedPrim Int64
int64Dec = BoundedPrim 20 B.int64Dec

intDec :: BoundedPrim Int
intDec = BoundedPrim 20 B.intDec

word8Dec :: BoundedPrim Word8
word8Dec = BoundedPrim 3 B.word8Dec

word16Dec :: BoundedPrim Word16
word16Dec = BoundedPrim 5 B.word16Dec

word32Dec :: BoundedPrim Word32
word32Dec = BoundedPrim 10 B.word32Dec

word64Dec :: BoundedPrim Word64
word64Dec = BoundedPrim 20 B.word64Dec

wordDec :: BoundedPrim Word
wordDec = BoundedPrim 20 B.wordDec

word8Hex :: BoundedPrim Word8
word8Hex = BoundedPrim 2 B.word8Hex

word16Hex :: BoundedPrim Word16
word16Hex = BoundedPrim 4 B.word16Hex

word32Hex :: BoundedPrim Word32
word32Hex = BoundedPrim 8 B.word32Hex

word64Hex :: BoundedPrim Word64
word64Hex = BoundedPrim 16 B.word64Hex

wordHex :: BoundedPrim Word
wordHex = BoundedPrim 16 B.wordHex

floatBE, floatLE, floatHost :: FixedPrim Float
floatBE = castFloatToWord32 >$< word32BE
floatLE = castFloatToWord32 >$< word32LE
floatHost = floatLE

doubleBE, doubleLE, doubleHost :: FixedPrim Double
doubleBE = castDoubleToWord64 >$< word64BE
doubleLE = castDoubleToWord64 >$< word64LE
doubleHost = doubleLE
