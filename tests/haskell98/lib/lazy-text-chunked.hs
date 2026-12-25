import qualified Data.Text as S
import qualified Data.Text.IO as SI
import qualified Data.Text.Lazy as T
import qualified Data.Text.Lazy.IO as TI
import qualified Data.Text.Lazy.Encoding as E
import qualified Data.Text.Lazy.Builder as B
import qualified Data.Text.Encoding as SE
import qualified Data.ByteString.Lazy as L
import Data.Text.Encoding.Error
import Control.Exception
import Data.Char
import qualified Data.Int
import Data.Functor.Identity
import System.IO
import System.Directory

ab :: T.Text
ab = T.fromChunks (map S.pack ["hello ", "wor", "", "ld and \233all", " that"])

p :: String -> T.Text
p = T.pack

main :: IO ()
main = do
  print (T.take 10 (T.cycle (p "abc")), T.take 5 (T.iterate succ 'a'), T.take 4 (T.repeat 'z'))
  print (T.take 12 (B.toLazyText (mconcat [ B.fromString (show n ++ ",") | n <- [1 ..] ])))
  print (take 3 (T.lines (T.pack (cycle "ab\ncd\n"))), T.take 9 (T.replace (p "b") (p "XY") (T.cycle (p "abc"))))
  print (length (T.toChunks ab), ab == T.fromStrict (T.toStrict ab), compare ab (p "hello"), T.length ab, T.compareLength (T.repeat 'x') 3)
  print (T.toUpper ab, T.toTitle (p "hello world and \201all that"), T.toCaseFold (p "Stra\223e"), T.reverse ab, T.intersperse '.' ab)
  print (T.splitOn (p "l") ab, T.splitOn (p "d and") ab, T.splitOn (p "zz") ab, T.split (== ' ') ab, T.split (== 'a') (p "aXa"))
  print (T.breakOn (p "ld a") ab, T.breakOnEnd (p "l") ab, T.breakOnAll (p "a") ab, T.breakOn (p "none") ab)
  print (T.replace (p "or") (p "<>") ab, T.replace (p "hello world and") T.empty ab, T.count (p "l") ab, T.count (p "aa") (p "aaaaa"))
  print (T.chunksOf 5 ab, T.justifyLeft 30 '.' ab, T.justifyRight 30 '.' ab, T.center 31 '.' ab, T.center 4 '-' (p "x"))
  print (T.strip (p "  a b  "), T.stripStart (p "  a"), T.stripEnd (p "a  "), T.dropAround (== '-') (p "--x--"), T.words (p " a  b\tc "))
  print (T.lines (p "a\n\nb\n"), T.lines (p "a\r\nb"), T.unlines [ab], T.unwords [ab, ab])
  print (T.commonPrefixes ab (p "hello wide"), T.stripPrefix (p "hello w") ab, T.stripSuffix (p "that") ab)
  print (T.isInfixOf (p "ld and") ab, T.isInfixOf (p "ldand") ab, T.isPrefixOf (p "hello wo") ab, T.isSuffixOf ab ab)
  print (T.group (p "aabccc"), T.groupBy (\a b -> isAlpha a == isAlpha b) ab, T.inits (p "abc"), T.tails (p "abc"))
  print (T.span isAlpha ab, T.break isSpace ab, T.takeWhileEnd isAlpha ab, T.dropWhileEnd isAlpha ab, T.splitAt 8 ab)
  print (runIdentity (T.spanM (Identity . isAlpha) ab), runIdentity (T.spanEndM (Identity . isAlpha) ab), T.isAscii ab)
  print (T.find (> 'n') ab, T.partition isAlpha ab, T.index ab 7, T.zip ab (p "xyz"), T.zipWith max ab (p "zzz"), T.filter isAlpha ab)
  print (T.mapAccumL (\n c -> (n + 1, if even n then toUpper c else c)) (0 :: Int) ab, T.mapAccumR (\n c -> (n + 1, c)) (0 :: Int) ab)
  print (T.scanl max 'a' ab, T.scanl1 max ab, T.scanr max 'a' ab, T.scanr1 max ab, T.replicate 3 (p "ab"), T.unfoldrN 3 (\n -> Just (n, succ n)) 'a')
  print (T.concatMap (\c -> p [c, c]) (p "abc"), T.transpose [p "abc", p "de"], T.intercalate (p ", ") [ab, ab], T.cons 'x' (T.snoc ab 'y'))
  print (T.uncons ab, T.unsnoc ab, T.head ab, T.last ab, T.init ab, T.tail ab, T.null ab, T.null T.empty)
  print (E.encodeUtf8 ab, E.decodeUtf8 (L.fromChunks (map L.toStrict (L.group (E.encodeUtf8 (p "\8364\8364a\233"))))))
  print (E.decodeUtf8With lenientDecode (L.pack [97, 0xC3, 98, 0xE2, 0x82]), either (const "bad") show (E.decodeUtf8' (L.pack [0xFF])))
  print (E.decodeUtf16LE (E.encodeUtf16LE (p "a\120120b")), E.decodeUtf32BE (E.encodeUtf32BE (p "a\120120b")), E.encodeUtf16BE (p "\120120"))
  print (SE.decodeASCII' (SE.encodeUtf8 (S.pack "ab")), SE.decodeASCII' (SE.encodeUtf8 (S.pack "\233")))
  r <- try (evaluate (T.length (E.decodeUtf8 (L.pack [97, 0xFF])))) :: IO (Either UnicodeException Data.Int.Int64)
  print r
  print (S.isAscii (S.pack "abc"), S.measureOff 2 (S.pack "a\233b"), S.measureOff 9 (S.pack "ab"), S.foldr' (:) [] (S.pack "xy"))
  let f = "lazytext.tmp"
  TI.writeFile f (T.replicate 20000 (p "line \233\n"))
  t <- TI.readFile f
  print (T.length t, length (T.lines t), T.takeEnd 6 t)
  TI.appendFile f (p "last")
  h <- openFile f ReadMode
  l <- TI.hGetLine h
  c <- SI.hGetChunk h
  r2 <- TI.hGetContents h
  print (l, S.length c > 0, T.takeEnd 6 r2, fromIntegral (S.length c) + T.length r2)
  removeFile f
