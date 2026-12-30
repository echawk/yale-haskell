{-# LANGUAGE PatternGuards #-}
-- Data.Text.Encoding (text): Text to and from encoded ByteStrings.
-- Yale Haskell's ByteStrings hold their bytes as Chars 0..255.
module Data.Text.Encoding (
    encodeUtf8, decodeUtf8, decodeUtf8', decodeUtf8With, decodeUtf8Lenient,
    decodeLatin1, decodeASCII, encodeUtf16LE, encodeUtf16BE, encodeUtf32LE,
    encodeUtf32BE, decodeUtf16LE, decodeUtf16BE, decodeUtf32LE, decodeUtf32BE,
    utf8Bytes, utf8DecodeWith, utf8DecodeAs, encodeUtf8Builder, encodeUtf8BuilderEscaped,
    decodeASCII', decodeASCIIPrefix, decodeUtf16LEWith, decodeUtf16BEWith,
    decodeUtf32LEWith, decodeUtf32BEWith,
    Decoding(..), streamDecodeUtf8, streamDecodeUtf8With
  ) where

import Control.Exception (evaluate, try)
import Data.Bits ((.&.), (.|.), shiftL, shiftR)
import Data.Char (chr, ord)
import qualified Data.ByteString as B
import Data.ByteString.Rep (unBS, bsFromString, c2w)
import qualified Data.ByteString.Builder as BB
import qualified Data.ByteString.Builder.Prim as BP
import Data.Word (Word8)
import qualified Data.Text as T
import Data.Text.Encoding.Error
import System.IO.Unsafe (unsafePerformIO)

-- the UTF-8 bytes of a String, as Chars
utf8Bytes :: String -> String
utf8Bytes = concatMap (map chr . enc . ord)
  where enc n
          | n < 0x80 = [n]
          | n < 0x800 = [0xC0 .|. shiftR n 6, 0x80 .|. (n .&. 0x3F)]
          | n < 0x10000 = [0xE0 .|. shiftR n 12, 0x80 .|. (shiftR n 6 .&. 0x3F),
                           0x80 .|. (n .&. 0x3F)]
          | otherwise = [0xF0 .|. shiftR n 18, 0x80 .|. (shiftR n 12 .&. 0x3F),
                         0x80 .|. (shiftR n 6 .&. 0x3F), 0x80 .|. (n .&. 0x3F)]

-- decode UTF-8 bytes (Chars 0..255), invalid ones given to the handler
utf8DecodeWith :: OnDecodeError -> String -> String
utf8DecodeWith = utf8DecodeAs "Data.Text.Encoding: Invalid UTF-8 stream"

-- (the handler is told the byte that begins the bad sequence; the last
-- byte, for a character cut off by the end)
utf8DecodeAs :: String -> OnDecodeError -> String -> String
utf8DecodeAs desc onErr = go
  where
    go [] = []
    go (c : cs)
      | b < 0x80 = c : go cs
      | b >= 0xC2 && b < 0xE0 = multi b 1 (b .&. 0x1F) 0x80 cs
      | b >= 0xE0 && b < 0xF0 = multi b 2 (b .&. 0x0F) 0x800 cs
      | b >= 0xF0 && b < 0xF5 = multi b 3 (b .&. 0x07) 0x10000 cs
      | otherwise = bad b cs
      where b = ord c
    multi b k acc minv cs =
      let (conts, rest) = splitAt k cs
          continue = all (\x -> ord x .&. 0xC0 == 0x80) conts
      in if length conts == k && continue
           then let v = foldl (\a x -> shiftL a 6 .|. (ord x .&. 0x3F)) acc conts
                in if v < minv || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)
                     then bad b cs
                     else chr v : go rest
           else bad (if continue && not (null conts) then ord (last conts) else b) cs
    bad b rest = case onErr desc
                            (Just (fromIntegral b)) of
                   Just r -> r : go rest
                   Nothing -> go rest

encodeUtf8 :: T.Text -> B.ByteString
encodeUtf8 t = bsFromString (utf8Bytes (T.unpack t))

decodeUtf8With :: OnDecodeError -> B.ByteString -> T.Text
decodeUtf8With onErr b = T.pack (utf8DecodeWith onErr (unBS b))

decodeUtf8 :: B.ByteString -> T.Text
decodeUtf8 = decodeUtf8With strictDecode

decodeUtf8Lenient :: B.ByteString -> T.Text
decodeUtf8Lenient = decodeUtf8With lenientDecode

decodeUtf8' :: B.ByteString -> Either UnicodeException T.Text
decodeUtf8' b = unsafePerformIO (try (evaluate (forceText (decodeUtf8 b))))
  where forceText t = T.length t `seq` t

decodeLatin1 :: B.ByteString -> T.Text
decodeLatin1 b = T.pack (unBS b)

decodeASCII :: B.ByteString -> T.Text
decodeASCII = decodeLatin1

bytesOf :: Int -> Bool -> Int -> String
bytesOf k bigEnd n =
  let bs = [ chr ((n `shiftR` (8 * i)) .&. 0xFF) | i <- [0 .. k - 1] ]
  in if bigEnd then reverse bs else bs

utf16 :: Bool -> String -> String
utf16 be = concatMap unit
  where unit c | ord c < 0x10000 = bytesOf 2 be (ord c)
               | otherwise = let v = ord c - 0x10000
                             in bytesOf 2 be (0xD800 + shiftR v 10) ++
                                bytesOf 2 be (0xDC00 + (v .&. 0x3FF))

encodeUtf16LE, encodeUtf16BE, encodeUtf32LE, encodeUtf32BE :: T.Text -> B.ByteString
encodeUtf16LE t = bsFromString (utf16 False (T.unpack t))
encodeUtf16BE t = bsFromString (utf16 True (T.unpack t))
encodeUtf32LE t = bsFromString (concatMap (bytesOf 4 False . ord) (T.unpack t))
encodeUtf32BE t = bsFromString (concatMap (bytesOf 4 True . ord) (T.unpack t))

decodeUtf16LE, decodeUtf16BE, decodeUtf32LE, decodeUtf32BE :: B.ByteString -> T.Text
decodeUtf16LE = decodeUtf16LEWith strictDecode
decodeUtf16BE = decodeUtf16BEWith strictDecode
decodeUtf32LE = decodeUtf32LEWith strictDecode
decodeUtf32BE = decodeUtf32BEWith strictDecode

decodeUtf16LEWith, decodeUtf16BEWith, decodeUtf32LEWith, decodeUtf32BEWith
  :: OnDecodeError -> B.ByteString -> T.Text
decodeUtf16LEWith h = T.pack . utf16Decode "UTF-16LE" h False . map ord . unBS
decodeUtf16BEWith h = T.pack . utf16Decode "UTF-16BE" h True . map ord . unBS
decodeUtf32LEWith h = T.pack . utf32Decode "UTF-32LE" h False . map ord . unBS
decodeUtf32BEWith h = T.pack . utf32Decode "UTF-32BE" h True . map ord . unBS

-- the handler's answer for an invalid unit at the bytes, one of which is
-- passed over
invalid :: String -> OnDecodeError -> ([Int] -> String) -> [Int] -> String
invalid name h go bs = case h ("Data.Text.Internal.Encoding.Fusion.stream" ++ name ++ ": Invalid "
                               ++ name ++ " stream") (Just (fromIntegral (head bs))) of
  Just r -> r : go (drop 1 bs)
  Nothing -> go (drop 1 bs)

utf16Decode :: String -> OnDecodeError -> Bool -> [Int] -> String
utf16Decode name h be = go
  where
    unit a b = if be then a * 256 + b else b * 256 + a
    go [] = []
    go bs@(a : b : r)
      | u < 0xD800 || u > 0xDFFF = chr u : go r
      | u < 0xDC00, c : d : r' <- r, l <- unit c d, l >= 0xDC00, l < 0xE000 =
          chr (0x10000 + shiftL (u - 0xD800) 10 + (l - 0xDC00)) : go r'
      where u = unit a b
    go bs = invalid name h go bs

utf32Decode :: String -> OnDecodeError -> Bool -> [Int] -> String
utf32Decode name h be = go
  where
    go [] = []
    go bs@(a : b : c : d : r)
      | n < 0x110000 && (n < 0xD800 || n > 0xDFFF) = chr n : go r
      where n = foldl (\x y -> x * 256 + y) 0 (if be then [a, b, c, d] else [d, c, b, a])
    go bs = invalid name h go bs

-- | Nothing when a byte is not ASCII.
decodeASCII' :: B.ByteString -> Maybe T.Text
decodeASCII' b = if B.all (< 0x80) b then Just (decodeLatin1 b) else Nothing

-- | The longest ASCII prefix, and what is after it (with its first byte).
decodeASCIIPrefix :: B.ByteString -> (T.Text, Maybe (Word8, B.ByteString))
decodeASCIIPrefix b = case B.span (< 0x80) b of
  (a, r) -> (decodeLatin1 a, fmap (\(w, _) -> (w, r)) (B.uncons r))

encodeUtf8Builder :: T.Text -> BB.Builder
encodeUtf8Builder = BB.byteString . encodeUtf8

-- | Each byte of the UTF-8 through the primitive (aeson's JSON escaping).
encodeUtf8BuilderEscaped :: BP.BoundedPrim Word8 -> T.Text -> BB.Builder
encodeUtf8BuilderEscaped p t = BP.primMapListBounded p (map c2w (unBS (encodeUtf8 t)))

-- Streaming decoding (conduit's decodeUtf8): each piece decodes up to
-- its last complete UTF-8 sequence; the bytes of an incomplete one are
-- kept for the next piece.
data Decoding = Some !T.Text !B.ByteString (B.ByteString -> Decoding)

instance Show Decoding where
  showsPrec d (Some t bs _) = showParen (d > 10) $
    showString "Some " . showsPrec 11 t . showString " " . showsPrec 11 bs . showString " _"

streamDecodeUtf8 :: B.ByteString -> Decoding
streamDecodeUtf8 = streamDecodeUtf8With strictDecode

streamDecodeUtf8With :: OnDecodeError -> B.ByteString -> Decoding
streamDecodeUtf8With onErr = go ""
  where
    go prev bs =
      let s = prev ++ unBS bs
          (done, rest) = splitAt (length s - incompleteUtf8Suffix s) s
      in Some (T.pack (utf8DecodeAs "Data.Text.Internal.Encoding: Invalid UTF-8 stream" onErr done)) (bsFromString rest) (go rest)

-- the length of an incomplete UTF-8 sequence at the end of the bytes
incompleteUtf8Suffix :: String -> Int
incompleteUtf8Suffix s =
  case [ (i, need (ord c)) | (i, c) <- zip [0 ..] lastFour, ord c .&. 0xC0 /= 0x80 ] of
    [] -> 0
    leads -> let (i, k) = last leads
                 avail = length lastFour - i
             in if k > avail then avail else 0
  where
    lastFour = reverse (take 4 (reverse s))
    need b | b < 0x80 = 1
           | b .&. 0xE0 == 0xC0 = 2
           | b .&. 0xF0 == 0xE0 = 3
           | b .&. 0xF8 == 0xF0 = 4
           | otherwise = 1
