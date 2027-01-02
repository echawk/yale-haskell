{-# LANGUAGE MagicHash, UnboxedTuples #-}
import GHC.Exts
import GHC.IO (IO(..))
import Control.Monad
data MBA = MBA (MutableByteArray# RealWorld)
new, newP :: Int -> IO MBA
new (I# n) = IO (\s -> case newByteArray# n s of (# s', b #) -> (# s', MBA b #))
newP (I# n) = IO (\s -> case newPinnedByteArray# n s of (# s', b #) -> (# s', MBA b #))
pinned :: MBA -> Bool
pinned (MBA b) = isTrue# (isMutableByteArrayPinned# b)
wr :: MBA -> Int -> Int -> IO ()
wr (MBA b) (I# i) (I# x) = IO (\s -> (# writeIntArray# b i x s, () #))
rd :: MBA -> Int -> IO Int
rd (MBA b) (I# i) = IO (\s -> case readIntArray# b i s of (# s', x #) -> (# s', I# x #))
size :: MBA -> IO Int
size (MBA b) = IO (\s -> case getSizeofMutableByteArray# b s of (# s', x #) -> (# s', I# x #))
resize :: MBA -> Int -> IO MBA
resize (MBA b) (I# n) = IO (\s -> case resizeMutableByteArray# b n s of (# s', c #) -> (# s', MBA c #))
main :: IO ()
main = do
  xs <- mapM new [8, 100, 3000, 4000, 100000]
  print (map pinned xs)
  ys <- mapM newP [8, 100, 4000]
  print (map pinned ys)
  as <- forM [1 .. 20000] $ \i -> do { a <- new 24; wr a 0 i; wr a 1 (i * 2); wr a 2 (negate i); return (i, a) }
  bad <- filterM (\(i, a) -> do { x <- rd a 0; y <- rd a 1; z <- rd a 2; return ((x, y, z) /= (i, 2 * i, negate i)) }) as
  print (length bad)
  let (_, a) = as !! 77
  b <- resize a 4000
  (,) <$> rd b 1 <*> size b >>= print
  c <- resize b 16
  (,) <$> rd c 0 <*> size c >>= print
