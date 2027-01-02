-- hGetBuf and hPutBuf move bytes, whatever the handle's encoding.
import Foreign
import System.IO
import System.Directory (getTemporaryDirectory, removeFile)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.ByteString.Internal as BI

main :: IO ()
main = do
  dir <- getTemporaryDirectory
  (path, h) <- openTempFile dir "raw.txt"
  hSetEncoding h utf8
  hPutStr h "λ → é\n"
  withArray [0xff, 0x00, 0xce, 0xbb, 0x0a :: Word8] $ \p -> hPutBuf h p 5
  hPutStr h "ok"
  hClose h
  B.readFile path >>= print . B.unpack
  r <- openFile path ReadMode
  hSetEncoding r utf8
  size <- hFileSize r
  bs <- BI.create (fromIntegral size) $ \p -> hGetBuf r p (fromIntegral size) >>= print
  print (B.unpack bs)
  n <- allocaBytes 8 $ \p -> hGetBuf r p 8
  eof <- hIsEOF r
  print (n, eof)
  hSeek r AbsoluteSeek 0
  m <- allocaBytes 100 $ \p -> do { k <- hGetBuf r p 100; (,) k <$> peekArray 4 p } :: IO (Int, [Word8])
  print m
  hClose r
  removeFile path
