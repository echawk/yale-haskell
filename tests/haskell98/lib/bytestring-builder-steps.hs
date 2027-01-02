-- Builders: the extremes of each number format, large and lazy output, and
-- steps of one's own (Data.ByteString.Builder.Internal).
import Data.ByteString.Builder
import Data.ByteString.Builder.Extra
import qualified Data.ByteString.Builder.Internal as I
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Lazy.Char8 as LC
import qualified Data.ByteString.Short as S
import Data.Int
import Data.Word
import Foreign
import System.IO (hSetBinaryMode, stdout)

p :: Builder -> IO ()
p = print . toLazyByteString

-- N copies of a byte, as the buffer has room
fill :: Int -> Word8 -> Builder
fill n0 w = I.builder (go n0)
  where
    go :: Int -> I.BuildStep r -> I.BuildStep r
    go 0 k r = k r
    go n k (I.BufferRange op ope)
      | op == ope = return (I.bufferFull 1 op (go n k))
      | otherwise = do
          let m = min n (ope `minusPtr` op)
          fillBytes op w m
          go (n - m) k (I.BufferRange (op `plusPtr` m) ope)

main :: IO ()
main = do
  mapM_ (p . int8) [minBound, -1, 0, maxBound]
  mapM_ (\b -> p (b minBound) >> p (b maxBound)) [int16BE, int16LE]
  mapM_ (\b -> p (b minBound) >> p (b maxBound) >> p (b 1)) [int32BE, int32LE]
  mapM_ (\b -> p (b minBound) >> p (b maxBound) >> p (b (-2))) [int64BE, int64LE]
  mapM_ (\b -> p (b maxBound) >> p (b 0x0102030405060708)) [word64BE, word64LE]
  mapM_ (\b -> p (b 1.5) >> p (b (-1/0))) [floatBE, floatLE]
  mapM_ (\b -> p (b 1.5) >> p (b (-0.0))) [doubleBE, doubleLE]
  p (int8Dec minBound <> char7 ' ' <> int16Dec minBound <> char7 ' ' <> int32Dec minBound <> char7 ' ' <> int64Dec minBound)
  p (word8Dec maxBound <> char7 ' ' <> word16Dec maxBound <> char7 ' ' <> word32Dec maxBound <> char7 ' ' <> word64Dec maxBound)
  p (integerDec (2 ^ 200) <> char7 ' ' <> integerDec (-(10 ^ 30)) <> char7 ' ' <> intDec (-1) <> wordDec 0)
  p (wordHex 0 <> char7 ' ' <> word8Hex 255 <> char7 ' ' <> word64Hex maxBound <> char7 ' ' <> word16Hex 0xabc)
  p (word8HexFixed 10 <> char7 ' ' <> word16HexFixed 10 <> char7 ' ' <> int32HexFixed (-2) <> char7 ' ' <> word64HexFixed 1)
  p (int8HexFixed (-1) <> floatHexFixed 1 <> doubleHexFixed (-2))
  p (floatDec 1.5e-3 <> char7 ' ' <> doubleDec (1/0) <> char7 ' ' <> doubleDec 123456789.25)
  p (foldMap charUtf8 "a\DEL\x80\x7ff\x800\xffff\x10000\x10ffff\xd800" <> stringUtf8 "λ\0z")
  p (char8 'λ' <> string8 "é→" <> string7 "é")
  p (byteString (C.pack "strict") <> lazyByteString (LC.pack "lazy") <> shortByteString (S.toShort (C.pack "short")))
  p (mempty <> mconcat [char7 'x', mempty, mconcat (replicate 3 (char7 'y'))])
  let big = B.replicate 100000 65
      l = toLazyByteString (char7 '<' <> byteString big <> char7 '|' <> byteStringCopy big <> byteStringInsert (C.pack "ins") <> lazyByteString (L.replicate 70000 66) <> char7 '>')
  print (L.length l, L.count 65 l, L.count 66 l, LC.head l, LC.last l)
  print (L.take 12 (toLazyByteString (foldMap intDec [1 ..])))
  print (L.take 5 (toLazyByteString (string7 (cycle "abc"))))
  print (L.take 3 (toLazyByteString (char7 'a' <> char7 'b' <> char7 'c' <> flush <> undefined)))
  let f = toLazyByteString (fill 3 120 <> fill 50000 121 <> char7 '!' <> fill 0 0)
  print (L.length f, L.count 120 f, L.count 121 f, LC.last f)
  p (I.ensureFree 100 <> word8 1 <> I.byteStringThreshold 2 (C.pack "abc") <> I.lazyByteStringCopy (LC.pack "de"))
  hSetBinaryMode stdout True
  hPutBuilder stdout (stringUtf8 "out: λ\n" <> foldMap (\i -> intDec i <> char7 ',') [1 .. 20] <> char7 '\n')
  print (toLazyByteStringWith (safeStrategy 16 16) (LC.pack "end") (foldMap word8Dec [1 .. 30]))
