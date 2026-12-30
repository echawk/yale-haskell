-- hSetEncoding, hSetNewlineMode, and bytes that are not text: files are
-- written and read back in each encoding.
module Main where

import Control.Exception
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as BC
import Data.Char (ord)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import System.Directory (getTemporaryDirectory, removeFile)
import System.IO

attempt :: IO a -> IO (Either String a)
attempt act = do
  r <- try act
  return (case r of Left e -> Left (dropPath (show (e :: IOException))); Right x -> Right x)

-- without the file's name, which is this run's
dropPath :: String -> String
dropPath s = case break (== ':') s of
  ('/' : _, _ : ' ' : rest) -> rest
  _ -> s

main :: IO ()
main = do
  dir <- getTemporaryDirectory
  (path, h0) <- openTempFile dir "enc.txt"
  hClose h0
  (bad, h1) <- openTempFile dir "bad.txt"       -- (GHC leaves it open, and locked)
  hClose h1
  let text = "a\233\8364\n\119070z\n"
      write enc nl s = file WriteMode $ \h -> do
        hSetEncoding h enc
        hSetNewlineMode h nl
        hPutStr h s
      -- (not withFile, which base 4.17 names in every error inside it)
      fileOf p mode act = do { h <- openFile p mode; r <- try (act h); hClose h
                             ; either (\e -> ioError (e :: IOException)) return r }
      file mode = fileOf path mode
      readBack = readBackOf path
      readBackOf p enc nl = attempt $ fileOf p ReadMode $ \h -> do
        hSetEncoding h enc
        hSetNewlineMode h nl
        s <- hGetContents h
        length s `seq` return s
      bytes = B.unpack <$> B.readFile path

  -- each encoding there and back
  mapM_ (\enc -> do
           write enc noNewlineTranslation text
           bs <- bytes
           print (enc, bs)
           readBack enc noNewlineTranslation >>= print)
        [utf8, utf8_bom, utf16, utf16le, utf16be, utf32, utf32le, utf32be]

  -- one byte a character
  write latin1 noNewlineTranslation "caf\233\n"
  bytes >>= print
  readBack latin1 noNewlineTranslation >>= print
  readBack utf8 noNewlineTranslation >>= print
  readBack char8 noNewlineTranslation >>= print
  attempt (write latin1 noNewlineTranslation "\8364\n") >>= print

  -- a byte that is not UTF-8, by each way of reading
  B.writeFile bad (B.pack [97, 98, 0xE9, 99, 10, 100, 10])
  attempt (readFile bad >>= \s -> length s `seq` return s) >>= print
  attempt (fileOf bad ReadMode hGetLine) >>= print
  attempt (fileOf bad ReadMode (\h -> hGetChar h >> hGetChar h >> hGetChar h)) >>= print
  attempt (TIO.readFile bad) >>= print
  fileOf bad ReadMode (\h -> hGetContents h >>= print . take 2)
  mapM_ (\n -> do
           enc <- mkTextEncoding n
           print enc
           readBackOf bad enc noNewlineTranslation >>= print)
        ["UTF-8//IGNORE", "ISO-8859-1"]
  attempt (mkTextEncoding "no-such") >>= print

  -- ByteStrings are bytes on a handle that is text
  let raw = B.pack [0, 200, 10, 255, 0xC3, 0xA9, 13, 10, 0xE2, 0x82]
  withFile path WriteMode $ \h -> hPutStr h "\233" >> B.hPutStr h raw >> hPutStr h "\8364"
  bytes >>= print
  withFile path ReadMode B.hGetContents >>= print . B.unpack
  withFile path ReadMode (\h -> do
    a <- B.hGet h 3
    b <- BC.hGetLine h
    c <- B.hGet h 4
    d <- B.hGetContents h
    print (map B.unpack [a, b, c, d]))

  -- newlines
  write utf8 (NewlineMode LF CRLF) "one\ntwo\n\nend"
  bytes >>= print
  readBack utf8 universalNewlineMode >>= print
  readBack utf8 noNewlineTranslation >>= print
  withFile path ReadMode $ \h -> do
    hSetNewlineMode h universalNewlineMode
    l <- hGetLine h
    cs <- mapM (const (hGetChar h)) [1 .. 4 :: Int]
    n <- hLookAhead h
    rest <- TIO.hGetContents h
    print (l, cs, n, rest)

  -- what a handle says its encoding is
  withFile path ReadMode $ \h -> do
    hGetEncoding h >>= print
    hSetEncoding h utf16
    hGetEncoding h >>= print
    hSetBinaryMode h True
    hGetEncoding h >>= print
  removeFile path
  removeFile bad
