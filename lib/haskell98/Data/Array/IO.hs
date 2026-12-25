-- Data.Array.IO (array)
module Data.Array.IO (
    IOArray, IOUArray, module Data.Array.MArray, hGetArray, hPutArray
  ) where

import Data.Array.Base
import Data.Array.MArray
import Data.Word (Word8)
import qualified Data.ByteString as B
import System.IO (Handle)

-- | Reads up to N bytes into the array, and how many there were.
hGetArray :: Handle -> IOUArray Int Word8 -> Int -> IO Int
hGetArray h arr n = do
  checkCount "hGetArray" arr n
  b <- B.hGet h n
  mapM_ (uncurry (unsafeWrite arr)) (zip [0 ..] (B.unpack b))
  return (B.length b)

-- | Writes the array's first N bytes.
hPutArray :: Handle -> IOUArray Int Word8 -> Int -> IO ()
hPutArray h arr n = do
  checkCount "hPutArray" arr n
  ws <- mapM (unsafeRead arr) [0 .. n - 1]
  B.hPut h (B.pack ws)

checkCount :: String -> IOUArray Int Word8 -> Int -> IO ()
checkCount fun arr n = do
  size <- getNumElements arr
  if n < 0 || n > size
    then ioError (userError (fun ++ ": illegal buffer size " ++ showsPrec 9 n []))
    else return ()
