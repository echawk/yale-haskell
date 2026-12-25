{-# LANGUAGE PatternSynonyms, ViewPatterns, MagicHash, UnboxedTuples #-}
-- Data.ByteString.Short (bytestring): ShortByteString.  Yale Haskell's
-- ByteString is already one packed string (Data.ByteString), so a
-- ShortByteString holds one and the conversions are free; it is a type
-- of its own, as bytestring's, so that a class may have instances for
-- both (digest's CRC32C).
module Data.ByteString.Short (
    ShortByteString(SBS), toShort, fromShort, pack, unpack, empty, null, length,
    index, indexMaybe, (!?), append, concat,
    snoc, cons, singleton, head, last, tail, init, reverse, uncons, unsnoc,
    map, intercalate, foldl, foldl', foldr, foldr', foldl1, foldl1', foldr1,
    foldr1', all, any, take, takeEnd, drop, dropEnd, takeWhile, takeWhileEnd,
    dropWhile, dropWhileEnd, filter, splitAt, span, spanEnd, break, breakEnd,
    partition, breakSubstring, split, splitWith, stripPrefix, stripSuffix,
    isPrefixOf, isSuffixOf, isInfixOf, replicate, unfoldr, unfoldrN, elem,
    find, elemIndex, elemIndices, findIndex, findIndices, count, isValidUtf8,
    packCString, packCStringLen, useAsCString, useAsCStringLen
  ) where

import Prelude hiding (
    head, last, tail, init, reverse, map, foldl, foldl1, foldr, foldr1, all,
    any, take, drop, takeWhile, dropWhile, filter, splitAt, span, break,
    replicate, elem, null, length, concat)
import qualified Prelude as P
import qualified Data.ByteString as B
import Data.ByteString (ByteString)
import Data.ByteString.Short.Rep (ShortByteString(..))
import Data.Word (Word8)
import Data.ByteString.Rep (unBS, bsFromString, c2w, w2c)
import Foreign.C.String (CString, CStringLen)
import GHC.Exts hiding (toList, fromList, fromListN)

toShort :: ByteString -> ShortByteString
toShort = ShortByteString

fromShort :: ShortByteString -> ByteString
fromShort (ShortByteString b) = b

pack :: [Word8] -> ShortByteString
pack = toShort . B.pack

unpack :: ShortByteString -> [Word8]
unpack = B.unpack . fromShort

empty :: ShortByteString
empty = toShort B.empty

null :: ShortByteString -> Bool
null = B.null . fromShort

length :: ShortByteString -> Int
length = B.length . fromShort

index :: ShortByteString -> Int -> Word8
index s = B.index (fromShort s)

indexMaybe, (!?) :: ShortByteString -> Int -> Maybe Word8
indexMaybe s = B.indexMaybe (fromShort s)
(!?) = indexMaybe

append :: ShortByteString -> ShortByteString -> ShortByteString
append a b = toShort (B.append (fromShort a) (fromShort b))

concat :: [ShortByteString] -> ShortByteString
concat = toShort . B.concat . P.map fromShort

-- bytestring 0.11.1's constructor, a byte array (copied each way)
pattern SBS :: ByteArray# -> ShortByteString
pattern SBS arr <- (toByteArray -> ByteArrayBox arr)
  where SBS arr = fromByteArray arr

data ByteArrayBox = ByteArrayBox ByteArray#

toByteArray :: ShortByteString -> ByteArrayBox
toByteArray bs =
  let ws = P.map c2w (unBS (fromShort bs))
      n = P.length ws
  in runRW# (\s -> case newByteArray# n s of
       (# s1, mb #) -> case fill mb 0 ws s1 of
         s2 -> case unsafeFreezeByteArray# mb s2 of (# _, b #) -> ByteArrayBox b)
  where fill _ _ [] s = s
        fill mb i (w : rest) s = fill mb (i + 1) rest (writeWord8Array# mb i (fromIntegral w) s)

fromByteArray :: ByteArray# -> ShortByteString
fromByteArray b = toShort (bsFromString [ w2c (fromIntegral (indexWord8Array# b i))
                                       | i <- [0 .. sizeofByteArray# b - 1] ])

snoc :: ShortByteString -> Word8 -> ShortByteString
snoc s w = toShort (B.snoc (fromShort s) w)

cons :: Word8 -> ShortByteString -> ShortByteString
cons w = on (B.cons w)

on :: (ByteString -> ByteString) -> ShortByteString -> ShortByteString
on f = toShort . f . fromShort

both :: (ByteString, ByteString) -> (ShortByteString, ShortByteString)
both (a, b) = (toShort a, toShort b)

singleton :: Word8 -> ShortByteString
singleton = toShort . B.singleton

head, last :: ShortByteString -> Word8
head = B.head . fromShort
last = B.last . fromShort

tail, init, reverse :: ShortByteString -> ShortByteString
tail = on B.tail
init = on B.init
reverse = on B.reverse

uncons :: ShortByteString -> Maybe (Word8, ShortByteString)
uncons s = fmap (\(w, r) -> (w, toShort r)) (B.uncons (fromShort s))

unsnoc :: ShortByteString -> Maybe (ShortByteString, Word8)
unsnoc s = fmap (\(r, w) -> (toShort r, w)) (B.unsnoc (fromShort s))

map :: (Word8 -> Word8) -> ShortByteString -> ShortByteString
map f = on (B.map f)

intercalate :: ShortByteString -> [ShortByteString] -> ShortByteString
intercalate s = toShort . B.intercalate (fromShort s) . P.map fromShort

foldl, foldl' :: (a -> Word8 -> a) -> a -> ShortByteString -> a
foldl f z = B.foldl f z . fromShort
foldl' f z = B.foldl' f z . fromShort

foldr, foldr' :: (Word8 -> a -> a) -> a -> ShortByteString -> a
foldr f z = B.foldr f z . fromShort
foldr' f z = B.foldr' f z . fromShort

foldl1, foldl1', foldr1, foldr1' :: (Word8 -> Word8 -> Word8) -> ShortByteString -> Word8
foldl1 f = B.foldl1 f . fromShort
foldl1' f = B.foldl1' f . fromShort
foldr1 f = B.foldr1 f . fromShort
foldr1' f = B.foldr1' f . fromShort

all, any :: (Word8 -> Bool) -> ShortByteString -> Bool
all p = B.all p . fromShort
any p = B.any p . fromShort

take, takeEnd, drop, dropEnd :: Int -> ShortByteString -> ShortByteString
take n = on (B.take n)
takeEnd n = on (B.takeEnd n)
drop n = on (B.drop n)
dropEnd n = on (B.dropEnd n)

takeWhile, takeWhileEnd, dropWhile, dropWhileEnd, filter
  :: (Word8 -> Bool) -> ShortByteString -> ShortByteString
takeWhile p = on (B.takeWhile p)
takeWhileEnd p = on (B.takeWhileEnd p)
dropWhile p = on (B.dropWhile p)
dropWhileEnd p = on (B.dropWhileEnd p)
filter p = on (B.filter p)

splitAt :: Int -> ShortByteString -> (ShortByteString, ShortByteString)
splitAt n = both . B.splitAt n . fromShort

span, spanEnd, break, breakEnd, partition
  :: (Word8 -> Bool) -> ShortByteString -> (ShortByteString, ShortByteString)
span p = both . B.span p . fromShort
spanEnd p = both . B.spanEnd p . fromShort
break p = both . B.break p . fromShort
breakEnd p = both . B.breakEnd p . fromShort
partition p = both . B.partition p . fromShort

breakSubstring :: ShortByteString -> ShortByteString -> (ShortByteString, ShortByteString)
breakSubstring p = both . B.breakSubstring (fromShort p) . fromShort

split :: Word8 -> ShortByteString -> [ShortByteString]
split w = P.map toShort . B.split w . fromShort

splitWith :: (Word8 -> Bool) -> ShortByteString -> [ShortByteString]
splitWith p = P.map toShort . B.splitWith p . fromShort

stripPrefix, stripSuffix :: ShortByteString -> ShortByteString -> Maybe ShortByteString
stripPrefix p = fmap toShort . B.stripPrefix (fromShort p) . fromShort
stripSuffix p = fmap toShort . B.stripSuffix (fromShort p) . fromShort

isPrefixOf, isSuffixOf, isInfixOf :: ShortByteString -> ShortByteString -> Bool
isPrefixOf p = B.isPrefixOf (fromShort p) . fromShort
isSuffixOf p = B.isSuffixOf (fromShort p) . fromShort
isInfixOf p = B.isInfixOf (fromShort p) . fromShort

replicate :: Int -> Word8 -> ShortByteString
replicate n w = toShort (B.replicate n w)

unfoldr :: (a -> Maybe (Word8, a)) -> a -> ShortByteString
unfoldr f = toShort . B.unfoldr f

unfoldrN :: Int -> (a -> Maybe (Word8, a)) -> a -> (ShortByteString, Maybe a)
unfoldrN n f z = case B.unfoldrN n f z of (b, r) -> (toShort b, r)

elem :: Word8 -> ShortByteString -> Bool
elem w = B.elem w . fromShort

find :: (Word8 -> Bool) -> ShortByteString -> Maybe Word8
find p = B.find p . fromShort

elemIndex :: Word8 -> ShortByteString -> Maybe Int
elemIndex w = B.elemIndex w . fromShort

elemIndices :: Word8 -> ShortByteString -> [Int]
elemIndices w = B.elemIndices w . fromShort

findIndex :: (Word8 -> Bool) -> ShortByteString -> Maybe Int
findIndex p = B.findIndex p . fromShort

findIndices :: (Word8 -> Bool) -> ShortByteString -> [Int]
findIndices p = B.findIndices p . fromShort

count :: Word8 -> ShortByteString -> Int
count w = B.count w . fromShort

isValidUtf8 :: ShortByteString -> Bool
isValidUtf8 = B.isValidUtf8 . fromShort

packCString :: CString -> IO ShortByteString
packCString p = fmap toShort (B.packCString p)

packCStringLen :: CStringLen -> IO ShortByteString
packCStringLen p = fmap toShort (B.packCStringLen p)

useAsCString :: ShortByteString -> (CString -> IO a) -> IO a
useAsCString = B.useAsCString . fromShort

useAsCStringLen :: ShortByteString -> (CStringLen -> IO a) -> IO a
useAsCStringLen = B.useAsCStringLen . fromShort
