-- GHC.IO.StdHandles (base)
module GHC.IO.StdHandles (
    stdin, stdout, stderr, openFile, openBinaryFile, openFileBlocking,
    withFile, withBinaryFile, withFileBlocking
  ) where

import System.IO

openFileBlocking :: FilePath -> IOMode -> IO Handle
openFileBlocking = openFile

withFileBlocking :: FilePath -> IOMode -> (Handle -> IO r) -> IO r
withFileBlocking = withFile
