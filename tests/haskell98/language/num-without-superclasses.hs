{-# LANGUAGE ScopedTypeVariables, FlexibleContexts, TypeOperators #-}
module Main where
-- numeric tower, arrays in ST, lazy dynamic programming, union-find, heaps, bits
import Control.Monad
import Control.Monad.ST
import Data.Array
import Data.Array.ST
import Data.Array.Unboxed (UArray)
import qualified Data.Array.Unboxed as U
import Data.Bits
import Data.Char
import Data.Complex
import Data.Fixed (mod', divMod', Centi, Milli)
import Data.Int
import Data.List
import Data.Ratio
import Data.STRef
import Data.Word
import Numeric
import qualified Data.Map as M
import qualified Data.Set as S
newtype Poly a = Poly [a] deriving Eq
norm :: (Eq a, Num a) => [a] -> [a]
norm = dropWhileEnd (== 0)
instance (Show a, Num a, Ord a) => Show (Poly a) where
  showsPrec d (Poly cs) = case [(c, i) | (c, i) <- reverse (zip cs [0 :: Int ..]), c /= 0] of
    [] -> showString "0"
    t : ts -> showParen (d > 6 && not (null ts)) (term t . foldr (.) id [showString (if c < 0 then " - " else " + ") . term (abs c, i) | (c, i) <- ts])
    where term (c, i) | i == 0 = showsPrec 7 c | c == 1 = pw i | otherwise = showsPrec 7 c . pw i
          pw 1 = showChar 'x'; pw i = showString "x^" . shows i
instance (Eq a, Num a) => Num (Poly a) where
  Poly a + Poly b = Poly (norm (zipLong a b)) where { zipLong (x : xs) (y : ys) = x + y : zipLong xs ys; zipLong xs [] = xs; zipLong [] ys = ys }
  Poly a * Poly b = Poly (norm [sum [a !! i * b !! (k - i) | i <- [0 .. k], i < length a, k - i < length b] | k <- [0 .. length a + length b - 2]])
  negate (Poly a) = Poly (map negate a); abs = id; signum = id; fromInteger n = Poly (norm [fromInteger n])
polyDivMod :: (Eq a, Fractional a) => Poly a -> Poly a -> (Poly a, Poly a)
polyDivMod (Poly a) (Poly b) = go [] a where
  go q r | length r < length b = (Poly (norm q), Poly r)
         | otherwise = let { c = last r / last b; k = length r - length b; r' = norm (zipWith (-) r (replicate k 0 ++ map (c *) b)) } in go (zipWith' (+) q (replicate k 0 ++ [c])) r'
  zipWith' f (x : xs) (y : ys) = f x y : zipWith' f xs ys
  zipWith' _ xs [] = xs; zipWith' _ [] ys = ys
x :: Num a => Poly a
x = Poly [0, 1]
components :: Int -> [(Int, Int)] -> [[Int]]
components n es = M.elems (M.fromListWith (flip (++)) [(r, [i]) | (i, r) <- U.assocs roots]) where
  roots :: UArray Int Int
  roots = runSTUArray $ do
    p <- newListArray (0, n - 1) [0 ..]
    let find i = do { q <- readArray p i; if q == i then pure i else do { r <- find q; writeArray p i r; pure r } }
    forM_ es $ \(a, b) -> do { ra <- find a; rb <- find b; when (ra /= rb) (writeArray p (max ra rb) (min ra rb)) }
    forM_ [0 .. n - 1] find
    pure p
lcs :: String -> String -> String
lcs a b = reverse (walk (m, n) []) where
  (m, n) = (length a, length b)
  (aa, ba) = (listArray (1, m) a, listArray (1, n) b)
  t = array ((0, 0), (m, n)) [((i, j), f i j) | i <- [0 .. m], j <- [0 .. n]] :: Array (Int, Int) Int
  f 0 _ = 0; f _ 0 = 0
  f i j | aa ! i == ba ! j = t ! (i - 1, j - 1) + 1 | otherwise = max (t ! (i - 1, j)) (t ! (i, j - 1))
  walk (0, _) acc = reverse acc; walk (_, 0) acc = reverse acc
  walk (i, j) acc | aa ! i == ba ! j = walk (i - 1, j - 1) (aa ! i : acc) | t ! (i - 1, j) >= t ! (i, j - 1) = walk (i - 1, j) acc | otherwise = walk (i, j - 1) acc
heapSort :: forall a. Ord a => [a] -> [a]
heapSort xs = elems (runSTArray (do { a <- newListArray (0, n - 1) xs; forM_ [n `div` 2 - 1, n `div` 2 - 2 .. 0] (\i -> sift a i n); forM_ [n - 1, n - 2 .. 1] (\e -> swap a 0 e >> sift a 0 e); pure a })) where
  n = length xs
  swap a i j = do { u <- readArray a i; v <- readArray a j; writeArray a i v; writeArray a j u }
  sift :: STArray s Int a -> Int -> Int -> ST s ()
  sift a i e = do
    let l = 2 * i + 1
    when (l < e) $ do
      c <- if l + 1 < e then do { u <- readArray a l; v <- readArray a (l + 1); pure (if v > u then l + 1 else l) } else pure l
      u <- readArray a i; v <- readArray a c
      when (v > u) (swap a i c >> sift a c e)
fft :: [Complex Double] -> [Complex Double]
fft [a] = [a]
fft as = zipWith (+) es ts ++ zipWith (-) es ts where { (e, o) = (map snd (filter (even . fst) ix), map snd (filter (odd . fst) ix)); ix = zip [0 :: Int ..] as; es = fft e; n = length as; ts = zipWith (*) (fft o) [cis (-2 * pi * fromIntegral k / fromIntegral n) | k <- [0 .. n `div` 2 - 1]] }
crc32 :: String -> Word32
crc32 = complement . foldl' (\c ch -> (tbl U.! fromIntegral ((c `xor` fromIntegral (ord ch)) .&. 0xff)) `xor` (c `shiftR` 8)) 0xffffffff where
  tbl = U.listArray (0, 255) [iterate (\c -> if testBit c 0 then 0xEDB88320 `xor` (c `shiftR` 1) else c `shiftR` 1) i !! 8 | i <- [0 .. 255]] :: UArray Word8 Word32
main :: IO ()
main = do
  let p = (x + 1) ^ 3 - 2 * x :: Poly Integer
  print p; print (Just (negate p)); print (p * (x - 1))
  print (polyDivMod (x ^ 3 - 1 :: Poly Rational) (x - 1))
  print (components 9 [(0, 3), (3, 5), (1, 2), (7, 8), (8, 1)])
  putStrLn (lcs "nematode knowledge" "empty bottle")
  print (heapSort "the quick brown fox", heapSort [3.5, -1, 2 :: Double])
  putStrLn (unwords [showFFloat (Just 3) (magnitude c + 0) "" | c <- fft (map (:+ 0) [1, 2, 3, 4, 0, 0, 0, 0])])
  putStrLn (showHex (crc32 "123456789") "")
  print (7.5 `mod'` 2 :: Double, (-7.5) `divMod'` 2 :: (Int, Double), 3.14159 :: Centi, 2 / 3 :: Milli)
  print (fromIntegral (300 :: Int) :: Word8, fromIntegral (200 :: Word8) :: Int8, popCount (0xF0F0 :: Word16), rotateL (0x81 :: Word8) 1, (minBound :: Int8) `quot` 2, shiftR (-8 :: Int8) 1, countLeadingZeros (1 :: Word16))
  print (toRational (0.1 :: Float), fromRational (7 % 4) :: Double, truncate (-2.5 :: Double) :: Int, round 2.5 :: Int, round 3.5 :: Int, ceiling (-0.5) :: Int)
  print (showEFloat (Just 2) 12345.678 "", showGFloat (Just 2) 0.01 "", showOct (64 :: Int) "", readHex "ff" :: [(Int, String)], floatToDigits 2 (0.375 :: Double))
  print (mkPolar 1 (pi / 2) - (0 :+ 1) == 0, realPart ((1 :+ 2) * (3 :+ 4)), phase ((-1) :+ 0))
  print (S.toList (S.map (`div` 2) (S.fromList [1 .. 9])), U.accumArray (+) 0 ('a', 'e') [(c, 1) | c <- "abacabad", c <= 'e'] :: UArray Char Int)
  print (bounds (ixmap (0, 2) (\i -> (i, i)) (listArray ((0, 0), (2, 2)) [1 .. 9 :: Int]) // [(1, 0)]), gcd (-12) 18, lcm 4 6 :: Int, isInfinite (1 / 0 :: Double), decodeFloat (1.5 :: Double), significand (8 :: Double), exponent (8 :: Double))
