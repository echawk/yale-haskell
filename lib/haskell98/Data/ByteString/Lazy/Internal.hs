{-# LANGUAGE TypeFamilies #-}
-- Data.ByteString.Lazy.Internal (bytestring): the lazy ByteString, a lazy
-- list of nonempty strict chunks.
module Data.ByteString.Lazy.Internal (
    ByteString(Empty, Chunk), LazyByteString, chunk, packBytes, packChars,
    unpackBytes, unpackChars, fromStrict, toStrict, foldrChunks,
    foldlChunks, foldlChunks', defaultChunkSize, smallChunkSize,
    chunkOverhead, invariant, checkInvariant, hGetContents
  ) where

import PreludeModern (Semigroup((<>)), Monoid(mempty, mconcat))
import Data.String (IsString(fromString))
import Data.Word (Word8)
import ControlDeepSeqBase (NFData(rnf))
import qualified Data.ByteString as S
import qualified Data.ByteString.Char8 as SC
import qualified Data.ByteString.Rep as R
import Data.Text.Rep (Text(Text))
import IOBase (Handle(Handle))
import System.IO.Unsafe (unsafeInterleaveIO)
import TextPrims (primHSemiClose, primBytesHPiece)
import qualified GHC.IsList
import qualified DataDataBase as D

data ByteString = Empty | Chunk !S.ByteString ByteString

type LazyByteString = ByteString

instance Eq ByteString where
  Empty == Empty = True
  Empty == _ = False
  _ == Empty = False
  Chunk a as == Chunk b bs = case compare la lb of
      EQ -> a == b && as == bs
      LT -> a == S.take la b && as == Chunk (S.drop la b) bs
      GT -> S.take lb a == b && Chunk (S.drop lb a) as == bs
    where la = S.length a
          lb = S.length b

instance Ord ByteString where
  compare Empty Empty = EQ
  compare Empty _ = LT
  compare _ Empty = GT
  compare (Chunk a as) (Chunk b bs) = case compare la lb of
      EQ -> next (compare a b) (compare as bs)
      LT -> next (compare a (S.take la b)) (compare as (Chunk (S.drop la b) bs))
      GT -> next (compare (S.take lb a) b) (compare (Chunk (S.drop lb a) as) bs)
    where la = S.length a
          lb = S.length b
          next EQ r = r
          next r _ = r

instance Semigroup ByteString where
  a <> b = foldrChunks Chunk b a

instance Monoid ByteString where
  mempty = Empty
  mconcat = foldr (<>) Empty

instance Show ByteString where
  showsPrec p t = showsPrec p (unpackChars t)

instance Read ByteString where
  readsPrec p s = [(packChars x, r) | (x, r) <- readsPrec p s]

instance IsString ByteString where
  fromString = packChars

instance NFData ByteString where
  rnf Empty = ()
  rnf (Chunk _ cs) = rnf cs

-- | A chunk, unless it is empty, before the rest.
chunk :: S.ByteString -> ByteString -> ByteString
chunk c cs = if S.null c then cs else Chunk c cs

foldrChunks :: (S.ByteString -> a -> a) -> a -> ByteString -> a
foldrChunks f z = go
  where go Empty = z
        go (Chunk c cs) = f c (go cs)

foldlChunks, foldlChunks' :: (a -> S.ByteString -> a) -> a -> ByteString -> a
foldlChunks f = go
  where go a Empty = a
        go a (Chunk c cs) = go (f a c) cs
foldlChunks' f = go
  where go a Empty = a
        go a (Chunk c cs) = let a' = f a c in a' `seq` go a' cs

fromStrict :: S.ByteString -> ByteString
fromStrict c = chunk c Empty

toStrict :: ByteString -> S.ByteString
toStrict Empty = S.empty
toStrict (Chunk c Empty) = c
toStrict t = S.concat (foldrChunks (:) [] t)

packBytes :: [Word8] -> ByteString
packBytes = packIn S.pack

packChars :: [Char] -> ByteString
packChars = packIn SC.pack

-- short chunks first, for a value of which little is wanted
packIn :: ([a] -> S.ByteString) -> [a] -> ByteString
packIn f = go 32
  where go _ [] = Empty
        go n xs = let (a, b) = splitAt n xs in Chunk (f a) (go (min (n * 2) smallChunkSize) b)

unpackBytes :: ByteString -> [Word8]
unpackBytes = foldrChunks (\c r -> S.unpack c ++ r) []

unpackChars :: ByteString -> [Char]
unpackChars = foldrChunks (\c r -> SC.unpack c ++ r) []

defaultChunkSize, smallChunkSize, chunkOverhead :: Int
defaultChunkSize = 32 * 1024 - chunkOverhead
smallChunkSize = 4 * 1024 - chunkOverhead
chunkOverhead = 16

-- | Every chunk is nonempty.
invariant :: ByteString -> Bool
invariant = foldrChunks (\c r -> not (S.null c) && r) True

checkInvariant :: ByteString -> ByteString
checkInvariant t = if invariant t then t else error "Data.ByteString.Lazy: invariant violation"

-- | The rest of the handle's bytes, read a chunk at a time as they are
-- wanted.
hGetContents :: Handle -> IO ByteString
hGetContents (Handle h) = primHSemiClose h >> pieces
  where pieces = unsafeInterleaveIO (do
          s <- primBytesHPiece h defaultChunkSize
          let c = R.BS (Text s)
          if S.null c then return Empty else fmap (Chunk c) pieces)

instance GHC.IsList.IsList ByteString where
  type Item ByteString = Word8
  fromList = packBytes
  toList = unpackBytes

packConstr :: D.Constr
packConstr = D.mkConstr packDataType "pack" [] D.Prefix
packDataType :: D.DataType
packDataType = D.mkDataType "Data.ByteString.Lazy.ByteString" [packConstr]

instance D.Data ByteString where
  gfoldl f z s = z packBytes `f` unpackBytes s
  toConstr _ = packConstr
  gunfold k z c = case D.constrIndex c of
    1 -> k (z packBytes)
    _ -> error "gunfold"
  dataTypeOf _ = packDataType
