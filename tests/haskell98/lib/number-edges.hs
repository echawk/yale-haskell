-- Numbers: every sized type's arithmetic at its bounds, and Double, Rational and Fixed.
{-# LANGUAGE ScopedTypeVariables, TypeApplications, NumericUnderscores, HexFloatLiterals, NegativeLiterals, BinaryLiterals #-}
import Control.Exception
import Data.Bits
import Data.Int
import Data.Word
import Data.Char
import Data.Ratio
import Data.Fixed
import Numeric
import Numeric.Natural
import Data.List
tr :: Show a => String -> a -> IO ()
tr n v = do { r <- try (evaluate (let s = show v in length s `seq` s)); putStrLn (n ++ ": " ++ either (\(e :: SomeException) -> "! " ++ takeWhile (/= '\n') (show e)) id r) }
ints :: forall a. (Bounded a, Integral a, FiniteBits a, Show a, Read a) => String -> a -> IO ()
ints n _ = do
  let xs = [minBound, minBound + 1, 0, 1, 2, 7, maxBound - 1, maxBound] :: [a]
  tr (n ++ " +") [x + y | x <- xs, y <- xs]
  tr (n ++ " *") [x * y | x <- xs, y <- xs]
  tr (n ++ " -") [negate x | x <- xs]
  tr (n ++ " abs") [(abs x, signum x) | x <- xs]
  tr (n ++ " qr") [quotRem x y | x <- xs, y <- xs, y /= 0, y /= -1]
  tr (n ++ " dm") [divMod x y | x <- xs, y <- xs, y /= 0, y /= -1]
  tr (n ++ " gcd") [(gcd x y, x ^ (2 :: Int)) | x <- drop 2 xs, y <- drop 2 xs]
  tr (n ++ " bits") [(popCount x, countLeadingZeros x, countTrailingZeros x, testBit x 3, complement x) | x <- xs]
  tr (n ++ " shifts") [[shiftL x k, shiftR x k, rotateL x k, rotateR x k] | x <- xs, k <- [0, 1, 5]]
  tr (n ++ " logic") [(x .&. y, x .|. y, xor x y) | x <- xs, y <- drop 4 xs]
  tr (n ++ " enum") (take 4 [maxBound - 2 :: a ..], [1, 3 .. 9 :: a], take 3 (reverse [minBound .. minBound + 3 :: a]))
  tr (n ++ " succ") (succ (maxBound :: a))
  tr (n ++ " pred") (pred (minBound :: a))
  tr (n ++ " min/-1") (minBound `div` (-1 :: a))
  tr (n ++ " read") (read "-3" :: a, read " ( 12 ) " :: a)
  tr (n ++ " conv") (map (fromIntegral :: a -> Word8) xs, map toInteger xs, map (realToFrac :: a -> Double) xs)
main = do
  ints "Int8" (0 :: Int8); ints "Int16" (0 :: Int16); ints "Int32" (0 :: Int32); ints "Int64" (0 :: Int64)
  ints "Word8" (0 :: Word8); ints "Word16" (0 :: Word16); ints "Word32" (0 :: Word32); ints "Word64" (0 :: Word64)
  tr "natural" (3 - 4 :: Natural)
  tr "natural2" (fromInteger (-1) :: Natural)
  tr "natural3" (2 ^ 70 `div` 3 :: Natural, pred 1 :: Natural)
  tr "natpred" (pred 0 :: Natural)
  tr "neg exp" (2 ^ (-1 :: Int) :: Int)
  tr "exps" (2 ^^ (-3 :: Int) :: Double, 2 ** 0.5 :: Double, (3 % 4) ^^ (-2 :: Int) :: Rational)
  let ds = [0, -0.0, 1, -1.5, 0.1, 1e7, 1.0e-2, 123456.789, 5.0e-324, 1.7976931348623157e308, 1 / 0, -1 / 0, 0 / 0, 2.5, 3.5, -2.5, 1e22, 1e21, 0.1 + 0.2] :: [Double]
  tr "doubles" ds
  tr "round" [(round x, truncate x, floor x, ceiling x) | x <- ds, abs x < 1e300, not (isNaN x)] 
  tr "decode" (map decodeFloat (take 9 ds), map significand (take 6 ds), map exponent (take 6 ds))
  tr "rational" (map toRational (take 8 ds))
  tr "fcls" [(isNaN x, isInfinite x, isNegativeZero x, isDenormalized x) | x <- ds]
  tr "show" [showEFloat (Just 2) x "" ++ " " ++ showFFloat (Just 3) x "" ++ " " ++ showGFloat (Just 2) x "" ++ " " ++ showFFloat Nothing x "" | x <- take 8 ds]
  tr "hexfloat" (map (`showHFloat` "") (take 8 ds), 0x1.8p3 :: Double)
  tr "atan2" [atan2 y x | y <- [0, -0.0, 1, -1], x <- [0, -0.0, 1, -1]] 
  -- (to 12 places: the last digits are the C library's)
  tr "trig" (map (\f -> fromIntegral (round (f 0.5 * 1e12) :: Integer) / 1e12) [sin, cos, tan, asin, acos, atan, sinh, cosh, tanh, asinh, atanh, exp, log, sqrt] :: [Double])
  tr "minmax" (max (0 / 0) 1 :: Double, min 1 (0 / 0) :: Double, compare (0 / 0) (1 :: Double), maximum [1, 0 / 0, 2 :: Double])
  tr "fixed" (3.14159 :: Centi, 2.5 * 1.5 :: Milli, (-7.25) `mod'` 2 :: Double, 7.5 `div'` 2 :: Int, resolution (1 :: Micro))
  tr "readf" (read "1e3" :: Double, read "NaN" :: Double, read "-Infinity" :: Double, reads "1.5e" :: [(Double, String)], reads "0x1F" :: [(Int, String)])
  tr "enumd" ([1.0, 1.5 .. 3.2] :: [Double], [10, 8 .. 1] :: [Double], [1 .. 3.5] :: [Float], succ 1.5 :: Double)
  tr "enumr" ([1 % 2 .. 3] :: [Rational], fromEnum (7 % 2 :: Rational), toEnum 3 :: Rational)
  tr "ratio" (map (\x -> (round x, truncate x, floor x, ceiling x, properFraction x)) [7 % 2, -7 % 2, 5 % 2, -1 % 3] :: [(Int, Int, Int, Int, (Int, Rational))])
  tr "approx" (approxRational (3.14159 :: Double) 0.001, showsPrec 8 (3 % 4 :: Rational) "", read "3 % 4" :: Rational)
  tr "integer" ((2 ^ 100 :: Integer) `quotRem` (-12345678901234567890), (2 ^ 100 :: Integer) `divMod` (-12345678901234567890), gcd (2 ^ 70) (6 ^ 40), lcm 12 18, shiftR (-5) 1 :: Integer, popCount (-5 :: Integer), testBit (-1 :: Integer) 200)
  tr "ibits" (complement 5 :: Integer, (-6) .&. 11 :: Integer, xor (-6) 11 :: Integer, bit 65 :: Integer, (2 ^ 65 + 1) `shiftL` 3 :: Integer)
  tr "chr" (chr 1114111, map digitToInt "9aF", ord maxBound, showLitChar '\DEL' "", showLitChar '\200' "1", show "\SO\&H\1234\&5")
  tr "chrbad" (chr 1114112)
  tr "digit" (digitToInt 'g')
  tr "readhex" (fst (head (readHex "ff_")), fst (head (readOct "17")), fst (head (readBin "1012")), showBin (10 :: Int) "", readSigned readDec "-12 x" :: [(Int, String)])
  tr "toEnum" (toEnum 5 :: Bool)
  tr "f2i" (truncate (1e10 :: Float) :: Integer, floor (-0.5 :: Float) :: Integer, fromIntegral (2 ^ 24 + 1 :: Int) :: Float, realToFrac (0.1 :: Float) :: Double, fromRational (1 % 3) :: Float)
  tr "scale" (scaleFloat 3 (1.5 :: Double), encodeFloat 3 4 :: Double, floatDigits (1 :: Float), floatRange (1 :: Double), encodeFloat 1 2000 :: Double, encodeFloat 1 (-2000) :: Double)
  tr "intervals" (foldl' (+) 0 (replicate 10 0.1) :: Double, sum (replicate 10 0.1) :: Float, product [1 .. 25] :: Double)
