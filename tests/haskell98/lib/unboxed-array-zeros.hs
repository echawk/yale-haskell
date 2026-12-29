-- newArray_ of an unboxed array: its type's zero, as GHC's.
import Data.Array.ST
import Data.Array.Unboxed
import Data.Array.IO
import Data.Word
import Data.Char (ord)
import Control.Monad
import Control.Monad.ST

counts :: String -> UArray Char Int
counts s = runSTUArray (do
  a <- newArray_ ('a', 'e')
  forM_ s (\c -> readArray a c >>= writeArray a c . (+ 1))
  return a)

dbl :: UArray Int Double
dbl = runSTUArray (newArray_ (0, 3) >>= \a -> writeArray a 2 1.5 >> return a)

main :: IO ()
main = do
  print (counts "abacabad")
  print dbl
  a <- newArray_ (0, 2) :: IO (IOUArray Int Bool)
  writeArray a 1 True
  getElems a >>= print
  b <- newArray_ (0, 2) :: IO (IOUArray Int Char)
  getElems b >>= print . map ord
  c <- newArray_ (0, 2) :: IO (IOUArray Int Word8)
  readArray c 0 >>= \x -> writeArray c 0 (x - 1)
  getAssocs c >>= print
