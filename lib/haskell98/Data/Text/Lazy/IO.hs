-- Data.Text.Lazy.IO (text): lazy Text read as it is wanted, and written a
-- chunk at a time.
module Data.Text.Lazy.IO (
    putStr, putStrLn, getLine, getContents, interact, readFile, writeFile,
    appendFile, hPutStr, hPutStrLn, hGetLine, hGetContents
  ) where

import Prelude hiding (putStr, putStrLn, getLine, getContents, interact,
                       readFile, writeFile, appendFile)
import System.IO (Handle, IOMode(..), openFile, withFile, stdin, stdout, hPutChar)
import qualified Data.Text.IO as S
import Data.Text.Lazy.Internal

putStr, putStrLn :: Text -> IO ()
putStr = hPutStr stdout
putStrLn = hPutStrLn stdout

getLine, getContents :: IO Text
getLine = hGetLine stdin
getContents = hGetContents stdin

interact :: (Text -> Text) -> IO ()
interact f = getContents >>= putStr . f

readFile :: FilePath -> IO Text
readFile f = openFile f ReadMode >>= hGetContents

writeFile, appendFile :: FilePath -> Text -> IO ()
writeFile f t = withFile f WriteMode (\h -> hPutStr h t)
appendFile f t = withFile f AppendMode (\h -> hPutStr h t)

hPutStr, hPutStrLn :: Handle -> Text -> IO ()
hPutStr h = foldrChunks (\c r -> S.hPutStr h c >> r) (return ())
hPutStrLn h t = hPutStr h t >> hPutChar h '\n'

hGetLine :: Handle -> IO Text
hGetLine h = fmap fromStrict (S.hGetLine h)
