{-# LANGUAGE MagicHash, UnboxedTuples, UnboxedSums, PatternGuards #-}
-- GHC.Num.Integer (ghc-bignum): Integer arithmetic under its primitive
-- names. Not here: the constructors IS, IP and IN and what works on a
-- BigNat#, as an Integer is a Lisp integer.
module GHC.Num.Integer (
    Integer, integerEq, integerEq#, integerNe, integerNe#, integerGt,
    integerGt#, integerLe, integerLe#, integerLt, integerLt#, integerGe,
    integerGe#, integerCompare, integerZero, integerOne, integerIsZero,
    integerIsOne, integerCheck, integerCheck#, integerAdd, integerMul,
    integerQuot, integerRem, integerAnd, integerOr, integerXor, integerGcd,
    integerLcm, integerNegate, integerSignum, integerSqr, integerQuotRem,
    integerQuotRem#, integerBit, integerShiftL, integerShiftR, integerLog2,
    integerLogBaseWord, integerToWord, integerFromWord, integerBit#,
    integerShiftL#, integerShiftR#, integerLog2#, integerLogBaseWord#,
    integerToWord#, integerFromWord#, integerTestBit, integerTestBit#,
    integerLogBase, integerLogBase#, integerIsPowerOf2#, integerSizeInBase#,
    integerSub, integerDiv, integerMod, integerDivMod, integerDivMod#,
    integerAbs, integerComplement, integerSignum#, integerIsNegative,
    integerIsNegative#, integerPopCount#, integerFromInt, integerToInt,
    integerFromInt#, integerToInt#, integerFromInt64#, integerToInt64#,
    integerFromWord64#, integerToWord64#, integerFromWordNeg#,
    integerFromWordSign#, integerFromWordList, integerFromNatural,
    integerToNaturalClamp, integerToNatural, integerToNaturalThrow,
    integerDecodeDouble#, integerEncodeDouble#, integerEncodeDouble,
    integerEncodeFloat#, integerGcde, integerRecipMod#, integerPowMod#
  ) where

import Control.Exception (throw, ArithException(DivideByZero))
import Data.Bits
import Data.Word (Word)
import Numeric.Natural (Natural)

b2i :: Bool -> Int
b2i b = if b then 1 else 0

integerEq :: Integer -> Integer -> Bool
integerEq = (==)

integerEq# :: Integer -> Integer -> Int
integerEq# a b = b2i (a == b)

integerNe :: Integer -> Integer -> Bool
integerNe = (/=)

integerNe# :: Integer -> Integer -> Int
integerNe# a b = b2i (a /= b)

integerGt :: Integer -> Integer -> Bool
integerGt = (>)

integerGt# :: Integer -> Integer -> Int
integerGt# a b = b2i (a > b)

integerLe :: Integer -> Integer -> Bool
integerLe = (<=)

integerLe# :: Integer -> Integer -> Int
integerLe# a b = b2i (a <= b)

integerLt :: Integer -> Integer -> Bool
integerLt = (<)

integerLt# :: Integer -> Integer -> Int
integerLt# a b = b2i (a < b)

integerGe :: Integer -> Integer -> Bool
integerGe = (>=)

integerGe# :: Integer -> Integer -> Int
integerGe# a b = b2i (a >= b)

integerCompare :: Integer -> Integer -> Ordering
integerCompare = compare

integerZero :: Integer
integerZero = 0

integerOne :: Integer
integerOne = 1

integerIsZero :: Integer -> Bool
integerIsZero = (== 0)

integerIsOne :: Integer -> Bool
integerIsOne = (== 1)

integerCheck :: Integer -> Bool
integerCheck _ = True

integerCheck# :: Integer -> Int
integerCheck# _ = 1

integerAdd :: Integer -> Integer -> Integer
integerAdd = (+)

integerMul :: Integer -> Integer -> Integer
integerMul = (*)

integerQuot :: Integer -> Integer -> Integer
integerQuot = quot

integerRem :: Integer -> Integer -> Integer
integerRem = rem

integerAnd :: Integer -> Integer -> Integer
integerAnd = (.&.)

integerOr :: Integer -> Integer -> Integer
integerOr = (.|.)

integerXor :: Integer -> Integer -> Integer
integerXor = xor

integerGcd :: Integer -> Integer -> Integer
integerGcd = gcd

integerLcm :: Integer -> Integer -> Integer
integerLcm = lcm

integerNegate :: Integer -> Integer
integerNegate = negate

integerSignum :: Integer -> Integer
integerSignum = signum

integerSqr :: Integer -> Integer
integerSqr n = n * n

integerQuotRem :: Integer -> Integer -> (Integer, Integer)
integerQuotRem = quotRem

integerQuotRem# :: Integer -> Integer -> (# Integer, Integer #)
integerQuotRem# a b = case quotRem a b of (q, r) -> (# q, r #)

integerBit :: Word -> Integer
integerBit i = bit (fromIntegral i)

integerShiftL :: Integer -> Word -> Integer
integerShiftL n i = shiftL n (fromIntegral i)

integerShiftR :: Integer -> Word -> Integer
integerShiftR n i = shiftR n (fromIntegral i)

integerLog2 :: Integer -> Word
integerLog2 n = if n <= 0 then 0 else integerLogBase 2 n

integerLogBaseWord :: Word -> Integer -> Word
integerLogBaseWord b = integerLogBase (fromIntegral b)

integerToWord :: Integer -> Word
integerToWord = fromIntegral

integerFromWord :: Word -> Integer
integerFromWord = fromIntegral

integerBit# :: Word -> Integer
integerBit# i = bit (fromIntegral i)

integerShiftL# :: Integer -> Word -> Integer
integerShiftL# n i = shiftL n (fromIntegral i)

integerShiftR# :: Integer -> Word -> Integer
integerShiftR# n i = shiftR n (fromIntegral i)

integerLog2# :: Integer -> Word
integerLog2# n = if n <= 0 then 0 else integerLogBase 2 n

integerLogBaseWord# :: Word -> Integer -> Word
integerLogBaseWord# b = integerLogBase (fromIntegral b)

integerToWord# :: Integer -> Word
integerToWord# = fromIntegral

integerFromWord# :: Word -> Integer
integerFromWord# = fromIntegral

integerTestBit :: Integer -> Word -> Bool
integerTestBit n i = testBit n (fromIntegral i)

integerTestBit# :: Integer -> Word -> Int
integerTestBit# n i = b2i (testBit n (fromIntegral i))

integerLogBase :: Integer -> Integer -> Word
-- the largest E with b ^ E <= n, by repeated squaring of the base
integerLogBase b n = if n < 1 then 0 else fst (go b)
  where go p | p > n = (0, n)
             | otherwise = case go (p * p) of
                 (e, r) | r >= p -> (2 * e + 1, r `quot` p)
                        | otherwise -> (2 * e, r)

integerLogBase# :: Integer -> Integer -> Word
integerLogBase# = integerLogBase

integerIsPowerOf2# :: Integer -> (# (# #) | Word #)
integerIsPowerOf2# n
  | n > 0 && n .&. (n - 1) == 0 = (# | integerLog2 n #)
  | otherwise = (# (# #) | #)

integerSizeInBase# :: Word -> Integer -> Word
integerSizeInBase# b n = if n == 0 then 0 else integerLogBaseWord b (abs n) + 1

integerSub :: Integer -> Integer -> Integer
integerSub = (-)

integerDiv :: Integer -> Integer -> Integer
integerDiv = div

integerMod :: Integer -> Integer -> Integer
integerMod = mod

integerDivMod :: Integer -> Integer -> (Integer, Integer)
integerDivMod = divMod

integerDivMod# :: Integer -> Integer -> (# Integer, Integer #)
integerDivMod# a b = case divMod a b of (q, r) -> (# q, r #)

integerAbs :: Integer -> Integer
integerAbs = abs

integerComplement :: Integer -> Integer
integerComplement = complement

integerSignum# :: Integer -> Int
integerSignum# n = fromInteger (signum n)

integerIsNegative :: Integer -> Bool
integerIsNegative = (< 0)

integerIsNegative# :: Integer -> Int
integerIsNegative# n = b2i (n < 0)

integerPopCount# :: Integer -> Int
integerPopCount# n = if n < 0 then negate (popCount (negate n)) else popCount n

integerFromInt :: Int -> Integer
integerFromInt = toInteger

integerToInt :: Integer -> Int
integerToInt = fromInteger

integerFromInt# :: Int -> Integer
integerFromInt# = toInteger

integerToInt# :: Integer -> Int
integerToInt# = fromInteger

integerFromInt64# :: Int -> Integer
integerFromInt64# = toInteger

integerToInt64# :: Integer -> Int
integerToInt64# = fromInteger

integerFromWord64# :: Word -> Integer
integerFromWord64# = toInteger

integerToWord64# :: Integer -> Word
integerToWord64# = fromInteger

integerFromWordNeg# :: Word -> Integer
integerFromWordNeg# w = negate (toInteger w)

integerFromWordSign# :: Int -> Word -> Integer
integerFromWordSign# s w = if s == 0 then toInteger w else negate (toInteger w)

integerFromWordList :: Bool -> [Word] -> Integer
-- (the most significant word first; True for a negative number)
integerFromWordList neg ws = if neg then negate n else n
  where n = foldl (\acc w -> acc * (toInteger (maxBound :: Word) + 1) + toInteger w) 0 ws

integerFromNatural :: Natural -> Integer
integerFromNatural = toInteger

integerToNaturalClamp :: Integer -> Natural
integerToNaturalClamp n = if n < 0 then 0 else fromInteger n

integerToNatural :: Integer -> Natural
-- (the absolute value)
integerToNatural n = fromInteger (abs n)

integerToNaturalThrow :: Integer -> Natural
integerToNaturalThrow = fromInteger

integerDecodeDouble# :: Double -> (# Integer, Int #)
integerDecodeDouble# x = case decodeFloat x of (m, e) -> (# m, e #)

integerEncodeDouble# :: Integer -> Int -> Double
integerEncodeDouble# = encodeFloat

integerEncodeDouble :: Integer -> Int -> Double
integerEncodeDouble = encodeFloat

integerEncodeFloat# :: Integer -> Int -> Float
integerEncodeFloat# = encodeFloat

integerGcde :: Integer -> Integer -> (Integer, Integer, Integer)
-- (g, x, y) with a*x + b*y = g = gcd a b
integerGcde 0 0 = (0, 0, 0)
integerGcde a b = fix (go (abs a) (abs b) 1 0 0 1)
  where go r0 r1 s0 s1 t0 t1
          | r1 == 0 = (r0, s0, t0)
          | otherwise = let q = r0 `quot` r1
                        in go r1 (r0 - q * r1) s1 (s0 - q * s1) t1 (t0 - q * t1)
        fix (g, s, t) = (g, if a < 0 then negate s else s, if b < 0 then negate t else t)

integerRecipMod# :: Integer -> Natural -> (# Natural | () #)
integerRecipMod# a m
  | m == 0 = throw DivideByZero
  | m > 1, (1, x, _) <- integerGcde (a `mod` toInteger m) (toInteger m) = (# fromInteger (x `mod` toInteger m) | #)
  | otherwise = (# | () #)

integerPowMod# :: Integer -> Integer -> Natural -> (# Natural | () #)
integerPowMod# b e m
  | m == 0 = throw DivideByZero
  | e >= 0 = (# power (b `mod` toInteger m) e | #)
  | otherwise = case integerRecipMod# b m of
      (# r | #) -> (# power (toInteger r) (negate e) | #)
      (# | u #) -> (# | u #)
  where power x n = fromInteger (go (x `mod` md) n (1 `mod` md))
        md = toInteger m
        go x n acc
          | n == 0 = acc
          | odd n = go (x * x `mod` md) (n `quot` 2) (acc * x `mod` md)
          | otherwise = go (x * x `mod` md) (n `quot` 2) acc
