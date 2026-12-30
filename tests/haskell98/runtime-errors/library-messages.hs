-- The messages of the Prelude's and the libraries' errors, as GHC's.
{-# LANGUAGE ScopedTypeVariables, TypeApplications #-}
import Control.Exception
import Data.Int
import Data.Word
import Data.Char
import Data.Array
import Data.Ratio
import Numeric
import Numeric.Natural
import qualified Data.List.NonEmpty as NE
import qualified Data.Map as M
import qualified Data.IntMap as IM
import qualified Data.Set as S
import qualified Data.Sequence as Seq
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as BC

import Data.Maybe
import Data.Bits
import Text.Read
data C = R | G | B deriving (Show, Eq, Ord, Enum, Bounded, Read, Ix)
tr :: Show a => String -> a -> IO ()
tr n v = do { r <- try (evaluate (let s = show v in length s `seq` s)); putStrLn (n ++ ": " ++ either (\(e :: SomeException) -> "! " ++ takeWhile (/= '\n') (show e)) id r) }
main = do
  tr "u1" (succ ()); tr "u2" (pred ()); tr "u3" (toEnum 1 :: ())
  tr "b1" (succ True); tr "b2" (pred False); tr "b3" (toEnum 2 :: Bool)
  tr "o1" (succ GT); tr "o2" (pred LT); tr "o3" (toEnum 9 :: Ordering)
  tr "c1" (succ maxBound :: Char); tr "c2" (pred minBound :: Char); tr "c3" (toEnum (-1) :: Char); tr "c4" (chr (-5))
  tr "i1" (succ maxBound :: Int); tr "i2" (pred minBound :: Int)
  tr "w1" (succ maxBound :: Word); tr "w2" (pred 0 :: Word); tr "w3" (toEnum (-1) :: Word); tr "w4" (toEnum 300 :: Word8); tr "w5" (toEnum 300 :: Int8)
  tr "d1" (succ B); tr "d2" (pred R); tr "d3" (toEnum 7 :: C); tr "d4" (toEnum (-7) :: C); tr "d5" (index (R, G) B); tr "d6" (read "X" :: C)
  tr "r1" (read "" :: Int); tr "r2" (read "1 2" :: Int); tr "r3" (readEither "z" :: Either String Int); tr "r4" (readEither "1 2" :: Either String Int)
  tr "e1" (2 ^ (-1 :: Int) :: Int); tr "e2" (2 ^^ (-1 :: Int) :: Double); tr "e3" (shiftL 1 (-1) :: Int); tr "e4" (shiftR 1 (-1) :: Word8); tr "e5" (2 ^ (-1 :: Integer) :: Natural)
  tr "a1" (listArray (0, 3) [1 :: Int ..] ! 5); tr "a2" (listArray ('a', 'c') [1 :: Int ..] ! 'z'); tr "a3" (listArray ((0, 0), (1, 1)) [1 :: Int ..] ! (2, 0)); tr "a4" (listArray (0 :: Integer, 3) [1 :: Int ..] ! 5); tr "a5" (array (0, 1) [(0, 'a')] ! (1 :: Int)); tr "a6" (listArray (0, 3) [1 :: Int ..] // [(9 :: Int, 1)]); tr "a7" (listArray (R, G) "ab" ! B); tr "a8" (index (1 :: Word8, 3) 9); tr "a9" (index ((1 :: Int, 'a'), (3, 'c')) (9, 'b'))
  tr "l1" (head ([] :: [Int])); tr "l2" (tail ([] :: [Int])); tr "l3" (last ([] :: [Int])); tr "l4" (init ([] :: [Int])); tr "l5" (maximum ([] :: [Int])); tr "l6" (minimum ([] :: [Int])); tr "l7" (foldr1 (+) ([] :: [Int])); tr "l8" (foldl1 (+) ([] :: [Int])); tr "l9" ([1 :: Int, 2] !! 5); tr "l10" ([1 :: Int, 2] !! (-1)); tr "l11" (take 1 (cycle ([] :: [Int])))
  tr "l12" (maximum (Nothing :: Maybe Int)); tr "l13" (foldr1 (+) (Nothing :: Maybe Int)); tr "l14" (foldl1 (+) (S.empty :: S.Set Int)); tr "l15" (minimum (M.empty :: M.Map Int Int))
  tr "m1" (fromJust (Nothing :: Maybe Int)); tr "m2" (M.fromList [(1 :: Int, 'a')] M.! 2); tr "m3" (M.findMin (M.empty :: M.Map Int Int)); tr "m4" (M.findMax (M.empty :: M.Map Int Int)); tr "m5" (M.elemAt 3 (M.fromList [(1 :: Int, 'a')])); tr "m6" (M.findIndex 3 (M.fromList [(1 :: Int, 'a')])); tr "m7" (M.deleteFindMin (M.empty :: M.Map Int Int)); tr "m8" (IM.fromList [(1, 'a')] IM.! 2); tr "m9" (IM.findMin (IM.empty :: IM.IntMap Int))
  tr "s1" (S.findMin (S.empty :: S.Set Int)); tr "s2" (S.elemAt 2 (S.fromList "ab")); tr "s3" (S.deleteFindMax (S.empty :: S.Set Int)); tr "s4" (Seq.index (Seq.fromList "ab") 4); tr "s5" (NE.fromList ([] :: [Int])); tr "s6" (S.findIndex 'z' (S.fromList "ab"))
  tr "y1" (B.head B.empty); tr "y2" (BC.last BC.empty); tr "y3" (B.index (BC.pack "ab") 7); tr "y4" (B.maximum B.empty); tr "y5" (B.tail B.empty); tr "y6" (B.foldl1 (+) B.empty)
  tr "n1" (intToDigit 16); tr "n2" (digitToInt 'x'); tr "n3" (showHex (-1 :: Int) ""); tr "n4" (showOct (-1 :: Integer) ""); tr "n6" (showIntAtBase 10 intToDigit (-3 :: Int) ""); tr "n7" (1 % 0 :: Rational); tr "n8" (recip 0 :: Rational); tr "n9" (toRational (0 / 0 :: Double)); tr "n10" (fromInteger (-3) :: Natural); tr "n11" (fromIntegral (-3 :: Int) :: Natural); tr "n12" (toEnum (-3) :: Natural); tr "n13" (pred 0 :: Natural); tr "n14" (truncate (-2.5 :: Double) :: Natural); tr "n15" (negate 3 :: Natural); tr "n16" (read "-3" :: Natural); tr "n17" (readHex "zz" :: [(Int, String)]); tr "n18" (toEnum (2 ^ 40) :: Char); tr "n19" (gcd 0 0 :: Int, lcm 0 3 :: Int, 5 `mod` (-3) :: Int); tr "n20" (minBound `div` (-1) :: Int); tr "n21" (fromEnum (2 ^ 70 :: Integer)); tr "n22" (lcm (minBound :: Int8) 3)
