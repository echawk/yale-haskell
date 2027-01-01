{-# LANGUAGE FlexibleContexts, ScopedTypeVariables #-}
-- dynamic programming, union-find, bfs grids, fenwick tree: array idioms
module Main where
import Data.Array.ST
import Data.Array.Unboxed
import Data.Array.IO
import qualified Data.Array as A
import qualified Data.Array.Base as B
import Control.Monad
import Control.Monad.ST
import Data.STRef
import Data.Bits
import Data.Word
import Data.Char

lcs :: String -> String -> Int
lcs a b = t ! (n, m)
  where n = length a; m = length b
        aa = listArray (1, n) a :: UArray Int Char
        ba = listArray (1, m) b :: UArray Int Char
        t = A.array ((0, 0), (n, m)) [((i, j), f i j) | i <- [0 .. n], j <- [0 .. m]] :: A.Array (Int, Int) Int
        f 0 _ = 0
        f _ 0 = 0
        f i j | aa ! i == ba ! j = 1 + t ! (i - 1, j - 1)
              | otherwise = max (t ! (i - 1, j)) (t ! (i, j - 1))

data UF s = UF { par :: STUArray s Int Int, rnk :: STUArray s Int Word8 }
newUF :: Int -> ST s (UF s)
newUF n = UF <$> newListArray (0, n - 1) [0 ..] <*> newArray (0, n - 1) 0
find :: UF s -> Int -> ST s Int
find u x = do { p <- readArray (par u) x; if p == x then pure x else do { r <- find u p; writeArray (par u) x r; pure r } }
union :: UF s -> Int -> Int -> ST s Bool
union u a b = do
  ra <- find u a; rb <- find u b
  if ra == rb then pure False else do
    ka <- readArray (rnk u) ra; kb <- readArray (rnk u) rb
    case compare ka kb of
      LT -> writeArray (par u) ra rb
      GT -> writeArray (par u) rb ra
      EQ -> writeArray (par u) rb ra >> writeArray (rnk u) ra (ka + 1)
    pure True
kruskal :: Int -> [(Int, Int, Int)] -> (Int, Int)
kruskal n es = runST $ do
  u <- newUF n; tot <- newSTRef 0
  ks <- forM es $ \(w, a, b) -> do { ok <- union u a b; when ok (modifySTRef' tot (+ w)); pure (fromEnum ok) }
  (,) (sum ks) <$> readSTRef tot

crcTable :: UArray Word8 Word32
crcTable = listArray (0, 255) [go 8 (fromIntegral i) | i <- [0 .. 255 :: Int]]
  where go :: Int -> Word32 -> Word32
        go 0 c = c
        go k c = go (k - 1) (if testBit c 0 then 0xEDB88320 `xor` shiftR c 1 else shiftR c 1)
crc32 :: String -> Word32
crc32 = complement . foldl step 0xffffffff . map (fromIntegral . ord)
  where step c b = crcTable ! fromIntegral (c `xor` b) `xor` shiftR c 8

-- polymorphic in the mutable array
reverseM :: (MArray a e m, Ix i, Enum i, Num i, Ord i) => a i e -> m ()
reverseM arr = getBounds arr >>= \(lo, hi) -> go lo hi
  where go i j | i >= j = pure ()
               | otherwise = do { x <- readArray arr i; y <- readArray arr j; writeArray arr i y; writeArray arr j x; go (succ i) (pred j) }

prefix :: forall e. (Num e, IArray UArray e) => UArray Int e -> UArray Int e
prefix a = listArray (lo, hi + 1) (scanl (+) 0 (elems a)) where (lo, hi) = bounds a

life :: UArray (Int, Int) Bool -> UArray (Int, Int) Bool
life g = listArray b [rule (g ! p) (length (filter id [g ! q | q <- nbrs p])) | p <- range b]
  where b = bounds g
        nbrs (r, c) = [q | dr <- [-1 .. 1], dc <- [-1 .. 1], (dr, dc) /= (0, 0), let q = (r + dr, c + dc), inRange b q]
        rule True n = n == 2 || n == 3
        rule False n = n == 3

main :: IO ()
main = do
  print (lcs "the quick brown fox jumps" "over the lazy dog quickly")
  print (kruskal 6 [(1, 0, 1), (2, 1, 2), (3, 0, 2), (4, 3, 4), (5, 4, 5), (6, 2, 3), (7, 0, 5)])
  print (crc32 "The quick brown fox jumps over the lazy dog")
  a <- newListArray (1, 7) "abcdefg" :: IO (IOUArray Int Char)
  reverseM a
  getElems a >>= putStrLn
  f <- freeze a :: IO (UArray Int Char)
  print f
  print (prefix (listArray (0, 4) [1 ..] :: UArray Int Double))
  let g0 = accumArray (\_ x -> x) False ((0, 0), (5, 5)) [((r, c), True) | (r, c) <- [(0, 1), (1, 2), (2, 0), (2, 1), (2, 2)]] :: UArray (Int, Int) Bool
  let gs = iterate life g0
  forM_ [0, 4, 12] $ \k -> print [p | (p, True) <- assocs (gs !! k)]
  m <- newArray ((0, 0), (2, 2)) 0 :: IO (IOUArray (Int, Int) Int)
  forM_ (range ((0, 0), (2, 2))) $ \(i, j) -> writeArray m (i, j) (i * 3 + j)
  t <- mapIndices ((0, 0), (2, 2)) (\(i, j) -> (j, i)) m
  getElems t >>= print
  n <- mapArray (* 2) m
  getAssocs n >>= print . take 4
  print (B.unsafeAt (listArray (5, 9) [10 ..] :: UArray Int Int) 2, B.numElements f)
  let u = listArray (0, 3) [1.5, 2.5, 3.5, 4.5] :: UArray Int Float
  print (sum (elems u), maximum (elems u))
