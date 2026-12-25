{-# LANGUAGE TypeFamilies #-}
-- Data.Text.Lazy.Internal (text): the lazy Text, a lazy list of nonempty
-- strict chunks.
module Data.Text.Lazy.Internal (
    Text(Empty, Chunk), LazyText, chunk, empty, fromStrict, toStrict,
    foldrChunks, foldlChunks, foldlChunks', equal, defaultChunkSize,
    smallChunkSize, chunkOverhead, lazyInvariant, strictInvariant,
    showStructure, hGetContents
  ) where

import PreludeModern (Semigroup((<>)), Monoid(mempty, mconcat))
import Data.String (IsString(fromString))
import ControlDeepSeqBase (NFData(rnf))
import qualified Data.Text as S
import qualified Data.Text.Rep as R
import IOBase (Handle(Handle))
import System.IO.Unsafe (unsafeInterleaveIO)
import Text.Printf (PrintfArg(formatArg), formatString)
import TextPrims (primHSemiClose, primTextHPiece)
import qualified GHC.IsList
import qualified DataDataBase as D

data Text = Empty | Chunk !S.Text Text

type LazyText = Text

instance Eq Text where
  Empty == Empty = True
  Empty == _ = False
  _ == Empty = False
  Chunk a as == Chunk b bs = case compare la lb of
      EQ -> a == b && as == bs
      LT -> a == S.take la b && as == Chunk (S.drop la b) bs
      GT -> S.take lb a == b && Chunk (S.drop lb a) as == bs
    where la = S.length a
          lb = S.length b

instance Ord Text where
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

instance Semigroup Text where
  a <> b = foldrChunks Chunk b a

instance Monoid Text where
  mempty = Empty
  mconcat = foldr (<>) Empty

instance Show Text where
  showsPrec p t = showsPrec p (unpackText t)

instance Read Text where
  readsPrec p s = [(packText x, r) | (x, r) <- readsPrec p s]

instance IsString Text where
  fromString = packText

instance NFData Text where
  rnf Empty = ()
  rnf (Chunk _ cs) = rnf cs

-- | A chunk, unless it is empty, before the rest.
chunk :: S.Text -> Text -> Text
chunk c cs = if S.null c then cs else Chunk c cs

foldrChunks :: (S.Text -> a -> a) -> a -> Text -> a
foldrChunks f z = go
  where go Empty = z
        go (Chunk c cs) = f c (go cs)

foldlChunks, foldlChunks' :: (a -> S.Text -> a) -> a -> Text -> a
foldlChunks f = go
  where go a Empty = a
        go a (Chunk c cs) = go (f a c) cs
foldlChunks' f = go
  where go a Empty = a
        go a (Chunk c cs) = let a' = f a c in a' `seq` go a' cs

fromStrict :: S.Text -> Text
fromStrict c = chunk c Empty

toStrict :: Text -> S.Text
toStrict Empty = S.empty
toStrict (Chunk c Empty) = c
toStrict t = S.concat (foldrChunks (:) [] t)

instance PrintfArg Text where
  formatArg = formatString . unpackText

unpackText :: Text -> String
unpackText = foldrChunks (\c r -> S.unpack c ++ r) []

packText :: String -> Text
packText [] = Empty
packText s = case splitAt defaultChunkSize s of (a, b) -> Chunk (S.pack a) (packText b)

empty :: Text
empty = Empty

equal :: Text -> Text -> Bool
equal = (==)

defaultChunkSize, smallChunkSize, chunkOverhead :: Int
defaultChunkSize = 16384 - chunkOverhead
smallChunkSize = 128 - chunkOverhead
chunkOverhead = 16

-- | Every chunk is nonempty.
strictInvariant :: Text -> Bool
strictInvariant = foldrChunks (\c r -> not (S.null c) && r) True

lazyInvariant :: Text -> Text
lazyInvariant = foldrChunks check Empty
  where check c r = if S.null c then error "Data.Text.Lazy: invariant violation" else Chunk c r

showStructure :: Text -> String
showStructure Empty = "Empty"
showStructure (Chunk t Empty) = "Chunk " ++ show t ++ " Empty"
showStructure (Chunk t ts) = "Chunk " ++ show t ++ " (" ++ showStructure ts ++ ")"

-- | The rest of the handle's text, read a chunk at a time as it is
-- wanted.
hGetContents :: Handle -> IO Text
hGetContents (Handle h) = primHSemiClose h >> pieces
  where pieces = unsafeInterleaveIO (do
          s <- primTextHPiece h defaultChunkSize
          let c = R.Text s
          if S.null c then return Empty else fmap (Chunk c) pieces)

instance GHC.IsList.IsList Text where
  type Item Text = Char
  fromList = fromString
  toList = unpackText

packConstr :: D.Constr
packConstr = D.mkConstr packDataType "pack" [] D.Prefix
packDataType :: D.DataType
packDataType = D.mkDataType "Data.Text.Lazy.Text" [packConstr]

instance D.Data Text where
  gfoldl f z s = z (fromString :: String -> Text) `f` unpackText s
  toConstr _ = packConstr
  gunfold k z c = case D.constrIndex c of
    1 -> k (z (fromString :: String -> Text))
    _ -> error "gunfold"
  dataTypeOf _ = packDataType
