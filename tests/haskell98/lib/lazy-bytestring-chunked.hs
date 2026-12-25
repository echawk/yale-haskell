import qualified Data.ByteString as S
import qualified Data.ByteString.Char8 as SC
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Lazy.Char8 as C
import qualified Data.ByteString.Builder as B
import qualified Data.ByteString.Short as Sh
import Data.List.NonEmpty (toList)
import Data.Char
import Data.Word
import System.IO
import System.Directory

ab :: C.ByteString
ab = C.fromChunks (map SC.pack ["hello ", "wor", "", "ld and all", " that"])

main :: IO ()
main = do
  print (C.take 10 (C.cycle (C.pack "abc")), C.last (C.take 5 (C.iterate id 'a')), L.take 4 (L.repeat 7))
  print (C.take 12 (B.toLazyByteString (mconcat [ B.intDec n <> B.char7 ',' | n <- [1 ..] ])))
  print (C.unpack (C.take 5 (C.pack (cycle "xyz"))), take 3 (C.lines (C.pack (cycle "ab\ncd\n"))))
  print (length (C.toChunks ab), ab, ab == C.pack "hello world and all that", compare ab (C.pack "hello"), compare (C.pack "hf") ab)
  print (C.length ab, C.head ab, C.last ab, C.tail ab, C.init ab, C.uncons ab, C.unsnoc ab)
  print (C.map toUpper ab, C.reverse ab, C.intersperse '-' ab)
  print (C.splitAt 8 ab, C.drop 7 ab, C.takeEnd 6 ab, C.dropEnd 6 ab)
  print (C.span (/= 'w') ab, C.break (== 'z') ab, C.spanEnd isAlpha ab, C.breakEnd (== 'd') ab)
  print (C.words ab, C.split ' ' ab, C.splitWith (`elem` "lo") ab, C.split 'x' C.empty, C.split 'a' (C.pack "aba"))
  print (C.lines (C.pack "a\n\nb\n"), C.lines (C.pack "a\n\nb"), C.unlines [ab, ab], C.unwords [ab, C.empty, ab])
  print (C.group (C.pack "aabccc"), C.groupBy (\a b -> isAlpha a == isAlpha b) ab)
  print (C.inits (C.fromChunks [SC.pack "ab", SC.pack "c"]), C.tails (C.fromChunks [SC.pack "ab", SC.pack "c"]))
  print (C.stripPrefix (C.pack "hello w") ab, C.stripSuffix (C.pack "that") ab, C.isPrefixOf (C.pack "hello wo") ab, C.isSuffixOf (C.pack "x") ab)
  print (C.elemIndex 'w' ab, C.elemIndexEnd 'l' ab, C.elemIndices 'l' ab, C.findIndex isSpace ab, C.count 'l' ab, C.index ab 9, ab C.!? 100)
  print (C.foldr (:) [] ab, C.foldl' (\n c -> n + ord c) 0 ab, C.foldr1 max ab, C.foldl1 min ab, C.maximum ab, C.minimum ab)
  print (C.mapAccumL (\n c -> (n + 1, if even n then toUpper c else c)) (0 :: Int) ab, C.mapAccumR (\n c -> (n + 1, if even n then toUpper c else c)) (0 :: Int) ab)
  print (C.scanl max 'a' ab, C.scanl1 max ab, C.scanr max 'a' ab, C.scanr1 max ab)
  print (C.zip ab (C.pack "xyz"), C.packZipWith max ab (C.pack "zzz"), C.partition isAlpha ab, C.filter (/= 'l') ab, C.concatMap (\c -> C.pack [c, c]) (C.pack "abc"))
  print (C.readInt (C.pack "-12 rest"), C.readInteger (C.pack "123456789012345678901x"), C.readInt (C.pack "x"), C.transpose [C.pack "abc", C.pack "de"], C.intercalate (C.pack ", ") [ab, ab])
  print (L.unpack (L.cons 1 (L.cons' 2 (L.snoc (L.pack [3]) 4))), L.length (L.replicate 100000 1), L.compareLength (L.repeat 1) 5)
  print (S.elemIndexEnd 1 (S.pack [1, 2, 1, 3]), S.scanl (+) 0 (S.pack [1, 2, 3]), S.scanr1 (+) (S.pack [1, 2, 3]), toList (S.initsNE (S.pack [1, 2])), S.packZipWith (*) (S.pack [2, 3]) (S.pack [4, 5, 6]))
  print (map (S.isValidUtf8 . S.pack) [[0x61], [0xC3, 0xA9], [0xC3], [0xC0, 0x80], [0xED, 0xA0, 0x80], [0xE2, 0x82, 0xAC], [0xF4, 0x90, 0x80, 0x80], [0xF0, 0x9F, 0x98, 0x80]])
  S.fromFilePath "caf\233" >>= print
  print (B.toLazyByteString (B.charUtf8 '\233' <> B.stringUtf8 "\8364x" <> B.char8 '\256' <> B.char7 '\200' <> B.string8 "\300"))
  print (B.toLazyByteString (B.byteStringHex (S.pack [1, 255]) <> B.floatHexFixed 1.5 <> B.doubleHexFixed (-2)))
  print (map B.toLazyByteString [B.formatDouble B.generic 1234.5, B.formatDouble B.scientific 1234.5, B.formatDouble (B.standard 2) 1234.567, B.formatDouble B.standardDefaultPrecision 1.0e-2, B.doubleDec 1e10, B.floatDec 0.1])
  let sh = Sh.pack [5, 3, 9]
  print (sh, Sh.map (+ 1) sh, Sh.uncons sh, Sh.span (> 4) sh, Sh.foldr (:) [] sh, Sh.elemIndex 9 sh, Sh.intercalate sh [sh, sh])
  let f = "lazybs.tmp"
  L.writeFile f (L.pack (take 100000 (cycle [0 .. 255])))
  big <- L.readFile f
  print (L.length big, length (L.toChunks big), L.foldl' (\n w -> n + fromIntegral w) (0 :: Int) big)
  L.appendFile f (C.pack "end")
  h <- openBinaryFile f ReadMode
  a <- L.hGet h 5
  s <- S.hGet h 70000
  r <- L.hGetContents h
  print (a, S.length s, L.length r, L.takeEnd 4 r)
  e <- hIsClosed h
  print e
  removeFile f
