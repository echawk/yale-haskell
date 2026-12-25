-- GHC.IOArray (base): arrays in IO.
module GHC.IOArray (
    IOArray, newIOArray, unsafeReadIOArray, unsafeWriteIOArray,
    readIOArray, writeIOArray, boundsIOArray
  ) where

import Data.Ix (Ix)
import Data.Array.Base (IOArray, newArray, readArray, writeArray, unsafeRead,
                        unsafeWrite, boundsIOArray)

newIOArray :: Ix i => (i, i) -> e -> IO (IOArray i e)
newIOArray = newArray

unsafeReadIOArray :: Ix i => IOArray i e -> Int -> IO e
unsafeReadIOArray = unsafeRead

unsafeWriteIOArray :: Ix i => IOArray i e -> Int -> e -> IO ()
unsafeWriteIOArray = unsafeWrite

readIOArray :: Ix i => IOArray i e -> i -> IO e
readIOArray = readArray

writeIOArray :: Ix i => IOArray i e -> i -> e -> IO ()
writeIOArray = writeArray
