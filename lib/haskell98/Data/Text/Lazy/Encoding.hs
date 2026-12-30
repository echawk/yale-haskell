-- Data.Text.Lazy.Encoding (text): lazy Text and lazy ByteStrings, a chunk
-- at a time.
module Data.Text.Lazy.Encoding (
    encodeUtf8, encodeUtf8Builder, encodeUtf8BuilderEscaped, decodeUtf8,
    decodeUtf8', decodeUtf8With, decodeLatin1, decodeASCII,
    encodeUtf16LE, encodeUtf16BE, encodeUtf32LE, encodeUtf32BE,
    decodeUtf16LE, decodeUtf16BE, decodeUtf32LE, decodeUtf32BE,
    decodeUtf16LEWith, decodeUtf16BEWith, decodeUtf32LEWith, decodeUtf32BEWith
  ) where

import Control.Exception (evaluate, try)
import qualified Data.ByteString as S
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Lazy.Internal as LI
import Data.ByteString.Rep (unBS)
import qualified Data.Text as ST
import qualified Data.Text.Lazy as TL
import qualified Data.Text.Lazy.Internal as TI
import qualified Data.Text.Encoding as E
import qualified Data.ByteString.Builder as BB
import qualified Data.ByteString.Builder.Prim as BP
import Data.Word (Word8)
import Data.Text.Encoding.Error (UnicodeException, OnDecodeError, strictDecode)
import System.IO.Unsafe (unsafePerformIO)

encoded :: (ST.Text -> S.ByteString) -> TL.Text -> L.ByteString
encoded f = TI.foldrChunks (LI.chunk . f) LI.Empty

encodeUtf8, encodeUtf16LE, encodeUtf16BE, encodeUtf32LE, encodeUtf32BE :: TL.Text -> L.ByteString
encodeUtf8 = encoded E.encodeUtf8
encodeUtf16LE = encoded E.encodeUtf16LE
encodeUtf16BE = encoded E.encodeUtf16BE
encodeUtf32LE = encoded E.encodeUtf32LE
encodeUtf32BE = encoded E.encodeUtf32BE

decodeUtf8 :: L.ByteString -> TL.Text
decodeUtf8 = decodeUtf8With strictDecode

decodeUtf8' :: L.ByteString -> Either UnicodeException TL.Text
decodeUtf8' b = unsafePerformIO (try (evaluate (TL.length t `seq` t)))
  where t = decodeUtf8 b

-- the bytes of a character that a chunk ends in wait for the next
decodeUtf8With :: OnDecodeError -> L.ByteString -> TL.Text
decodeUtf8With onErr = go (E.streamDecodeUtf8With onErr) S.empty
  where
    go _ left LI.Empty =
      TL.fromStrict (ST.pack (E.utf8DecodeAs "Data.Text.Internal.Encoding: Invalid UTF-8 stream" onErr
                                             (unBS left)))
    go k _ (LI.Chunk c cs) = case k c of
      E.Some t left k' -> TI.chunk t (go k' left cs)

decodeLatin1, decodeASCII :: L.ByteString -> TL.Text
decodeLatin1 = LI.foldrChunks (TI.chunk . E.decodeLatin1) TI.Empty
decodeASCII = LI.foldrChunks (TI.chunk . E.decodeASCII) TI.Empty

-- (decoded in one piece: a character may lie in two chunks)
decodeUtf16LE, decodeUtf16BE, decodeUtf32LE, decodeUtf32BE :: L.ByteString -> TL.Text
decodeUtf16LE = decodeUtf16LEWith strictDecode
decodeUtf16BE = decodeUtf16BEWith strictDecode
decodeUtf32LE = decodeUtf32LEWith strictDecode
decodeUtf32BE = decodeUtf32BEWith strictDecode

decodeUtf16LEWith, decodeUtf16BEWith, decodeUtf32LEWith, decodeUtf32BEWith
  :: OnDecodeError -> L.ByteString -> TL.Text
decodeUtf16LEWith h = TL.fromStrict . E.decodeUtf16LEWith h . L.toStrict
decodeUtf16BEWith h = TL.fromStrict . E.decodeUtf16BEWith h . L.toStrict
decodeUtf32LEWith h = TL.fromStrict . E.decodeUtf32LEWith h . L.toStrict
decodeUtf32BEWith h = TL.fromStrict . E.decodeUtf32BEWith h . L.toStrict

encodeUtf8Builder :: TL.Text -> BB.Builder
encodeUtf8Builder = BB.lazyByteString . encodeUtf8

encodeUtf8BuilderEscaped :: BP.BoundedPrim Word8 -> TL.Text -> BB.Builder
encodeUtf8BuilderEscaped p = BP.primMapLazyByteStringBounded p . encodeUtf8
