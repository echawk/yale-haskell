{-# LANGUAGE OverloadedStrings #-}
-- Every operation on the pieces of a long Text and ByteString gives what
-- it gives on a copy.
module Main where
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import qualified Data.Text.Encoding as TE
import qualified Data.Text.Lazy as TL
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.Map as M
import Data.Char
import Data.List (unfoldr, foldl')

base :: T.Text
base = T.concat [T.pack (show n ++ [' ', 'a' .. 'e'] ++ "\233\8364\n") | n <- [1 .. 60 :: Int]]

pieces :: [T.Text]
pieces = [T.drop 100 base, T.take 300 (T.drop 7 base), T.tail base, T.init (T.tail (T.tail base)),
          T.dropEnd 90 (T.drop 90 base), T.drop 200 (T.drop 33 base), T.drop 40 (T.take 120 base), base,
          T.stripStart (T.drop 102 base), T.strip (T.drop 2 base), T.dropWhile isDigit (T.drop 300 base)]

ops :: [(String, T.Text -> String)]
ops =
  [ ("length", show . T.length), ("head", show . T.head), ("last", show . T.last), ("index", show . flip T.index 30)
  , ("unpack", show . T.unpack), ("append", show . T.append "x"), ("append2", show . (<> "y")), ("self", show . (\t -> t <> t))
  , ("cons", show . T.cons 'q'), ("snoc", show . flip T.snoc 'q'), ("concat", show . T.concat . replicate 2)
  , ("intercalate", show . T.intercalate ", " . T.splitOn "b"), ("reverse", show . T.reverse)
  , ("upper", show . T.toUpper), ("map", show . T.map succ), ("filter", show . T.filter isDigit)
  , ("words", show . T.words), ("lines", show . T.lines), ("count", show . T.count "ab"), ("replace", show . T.replace "ab" "-")
  , ("breakOn", show . T.breakOn "20 "), ("breakOnEnd", show . T.breakOnEnd "a"), ("find", show . T.find (== '4'))
  , ("findIndex", show . T.findIndex (== '\n')), ("span", show . T.span (/= '\n')), ("spanEnd", show . T.dropWhileEnd (/= 'd'))
  , ("foldl'", show . T.foldl' (\h c -> (h * 31 + ord c) `mod` 1000003) 7), ("isPrefix", show . T.isPrefixOf (T.take 80 (T.drop 100 base)))
  , ("isSuffix", show . T.isSuffixOf (T.drop 500 base)), ("isInfix", show . T.isInfixOf "59 a"), ("chunks", show . T.chunksOf 77)
  , ("zip", show . take 3 . T.zip (T.drop 2 base)), ("utf8", show . TE.encodeUtf8), ("lazy", show . TL.fromStrict)
  , ("uncons", show . length . unfoldr T.uncons), ("strip", show . T.strip), ("justify", show . T.justifyLeft 800 '.')
  , ("copy", show . T.copy), ("any", show . T.any (== '9')), ("transpose", show . T.transpose . (: ["ab"])), ("split", show . T.split (== 'c'))
  , ("group", show . length . T.group), ("inits", show . length . T.inits), ("stripPrefix", show . T.stripPrefix (T.take 70 (T.drop 1 base))) ]

-- a copy made without the slices
flat :: T.Text -> T.Text
flat = T.pack . T.unpack

main :: IO ()
main = do
  print [(i, n) | (i, p) <- zip [0 :: Int ..] pieces, (n, f) <- ops, f p /= f (flat p)]
  print [(i, j) | (i, p) <- zip [0 :: Int ..] pieces, (j, q) <- zip [0 :: Int ..] pieces
                , compare p q /= compare (flat p) (flat q) || (p == q) /= (flat p == flat q)
                  || T.isPrefixOf p q /= T.isPrefixOf (flat p) (flat q) || T.isInfixOf p q /= T.isInfixOf (flat p) (flat q)]
  print (M.toList (M.map T.length (M.fromListWith T.append [(T.take 2 p, p) | p <- pieces])))
  print (foldl' (\h s -> (h * 131 + length s) `mod` 999983) 1 [f p | p <- pieces, (_, f) <- ops])
  TIO.putStr (T.drop 600 base)
  let b = TE.encodeUtf8 base
      bs = [B.drop 100 b, B.tail b, B.take 200 (B.drop 50 b), C.dropWhile isDigit (B.drop 300 b)]
  print [(B.length p, B.head p, B.foldl' (\h w -> (h * 7 + fromIntegral w) `mod` 1009) (1 :: Int) p, B.count 97 p) | p <- bs]
  print [p == B.pack (B.unpack p) | p <- bs]
  C.putStr (B.drop 700 b)
  print (TE.decodeUtf8 (B.drop 720 b))
  -- taken apart a character at a time: linear
  let long = T.replicate 30000 "abcdefgh"
      go :: Int -> T.Text -> Int
      go n t = case T.uncons t of { Nothing -> n; Just (c, r) -> go (if c == 'c' then n + 1 else n) r }
      goB :: Int -> B.ByteString -> Int
      goB n t = if B.null t then n else goB (n + fromIntegral (B.head t) `mod` 2) (B.tail t)
  print (go 0 long, goB 0 (TE.encodeUtf8 long))
