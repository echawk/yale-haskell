import Foreign
import Foreign.C.Types
import Control.Monad
import Control.Exception
import qualified Data.ByteString.Char8 as B
import qualified Data.ByteString.Internal as BI
main :: IO ()
main = do
  fps <- forM [1..2000 :: Int] $ \i -> do
    fp <- mallocForeignPtrBytes (i `mod` 50 * 8 + 8) :: IO (ForeignPtr Int64)
    withForeignPtr fp $ \p -> pokeArray p (replicate (i `mod` 50 + 1) (fromIntegral i))
    return (i, fp)
  oks <- forM fps $ \(i, fp) -> withForeignPtr fp $ \p -> do
    xs <- peekArray (i `mod` 50 + 1) p
    return (all (== fromIntegral i) xs && p `alignPtr` 16 == p)
  print (and oks)
  big <- mallocForeignPtrArray 100000 :: IO (ForeignPtr Int32)
  withForeignPtr big $ \p -> pokeArray p [1 .. 100000] >> peekElemOff p 99999 >>= print
  a0 <- mallocForeignPtrArray0 3 :: IO (ForeignPtr CChar)
  withForeignPtr a0 $ \p -> pokeArray0 0 p [65,66,67] >> peekArray0 0 p >>= print
  d <- mallocForeignPtr :: IO (ForeignPtr Double)
  withForeignPtr d $ \p -> poke p 2.5 >> peek p >>= print
  finalizeForeignPtr d
  r <- try (mallocForeignPtrBytes (-1) :: IO (ForeignPtr ())) :: IO (Either ErrorCall (ForeignPtr ()))
  print (either (const "negative") (const "ok") r)
  n <- foldM (\s i -> case B.pack (show i) of
        BI.BS fp len -> withForeignPtr fp (\p -> (+ s) . fromIntegral <$> peekByteOff' p (len - 1))) 0 [1 .. 30000 :: Int]
  print (n :: Int)
 where peekByteOff' p i = peekByteOff p i :: IO Word8
