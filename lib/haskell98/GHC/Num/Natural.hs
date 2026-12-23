{-# LANGUAGE MagicHash, UnboxedTuples, UnboxedSums #-}
-- GHC.Num.Natural (ghc-bignum): Natural arithmetic under its primitive
-- names. Not here: the constructors NS and NB and what works on a BigNat#.
module GHC.Num.Natural (
    Natural, naturalEq, naturalEq#, naturalNe, naturalNe#, naturalGt,
    naturalGt#, naturalLe, naturalLe#, naturalLt, naturalLt#, naturalGe,
    naturalGe#, naturalCompare, naturalZero, naturalOne, naturalIsZero,
    naturalIsOne, naturalCheck, naturalCheck#, naturalAdd, naturalMul,
    naturalQuot, naturalRem, naturalAnd, naturalOr, naturalXor, naturalGcd,
    naturalLcm, naturalNegate, naturalSignum, naturalSqr, naturalQuotRem,
    naturalQuotRem#, naturalBit, naturalShiftL, naturalShiftR, naturalLog2,
    naturalLogBaseWord, naturalToWord, naturalFromWord, naturalBit#,
    naturalShiftL#, naturalShiftR#, naturalLog2#, naturalLogBaseWord#,
    naturalToWord#, naturalFromWord#, naturalTestBit, naturalTestBit#,
    naturalLogBase, naturalLogBase#, naturalIsPowerOf2#, naturalSizeInBase#,
    naturalSub, naturalSubThrow, naturalSubUnsafe, naturalAndNot,
    naturalFromWord2#, naturalFromWordList, naturalToWordClamp,
    naturalPopCount, naturalSetBit, naturalClearBit, naturalComplementBit,
    naturalToWordClamp#, naturalPopCount#, naturalSetBit#, naturalClearBit#,
    naturalComplementBit#, naturalToWordMaybe#, naturalEncodeDouble#,
    naturalEncodeFloat#, naturalPowMod
  ) where

import Control.Exception (throw, ArithException(DivideByZero))
import Data.Bits
import Data.Word (Word)
import Numeric.Natural (Natural)

b2i :: Bool -> Int
b2i b = if b then 1 else 0

naturalEq :: Natural -> Natural -> Bool
naturalEq = (==)

naturalEq# :: Natural -> Natural -> Int
naturalEq# a b = b2i (a == b)

naturalNe :: Natural -> Natural -> Bool
naturalNe = (/=)

naturalNe# :: Natural -> Natural -> Int
naturalNe# a b = b2i (a /= b)

naturalGt :: Natural -> Natural -> Bool
naturalGt = (>)

naturalGt# :: Natural -> Natural -> Int
naturalGt# a b = b2i (a > b)

naturalLe :: Natural -> Natural -> Bool
naturalLe = (<=)

naturalLe# :: Natural -> Natural -> Int
naturalLe# a b = b2i (a <= b)

naturalLt :: Natural -> Natural -> Bool
naturalLt = (<)

naturalLt# :: Natural -> Natural -> Int
naturalLt# a b = b2i (a < b)

naturalGe :: Natural -> Natural -> Bool
naturalGe = (>=)

naturalGe# :: Natural -> Natural -> Int
naturalGe# a b = b2i (a >= b)

naturalCompare :: Natural -> Natural -> Ordering
naturalCompare = compare

naturalZero :: Natural
naturalZero = 0

naturalOne :: Natural
naturalOne = 1

naturalIsZero :: Natural -> Bool
naturalIsZero = (== 0)

naturalIsOne :: Natural -> Bool
naturalIsOne = (== 1)

naturalCheck :: Natural -> Bool
naturalCheck _ = True

naturalCheck# :: Natural -> Int
naturalCheck# _ = 1

naturalAdd :: Natural -> Natural -> Natural
naturalAdd = (+)

naturalMul :: Natural -> Natural -> Natural
naturalMul = (*)

naturalQuot :: Natural -> Natural -> Natural
naturalQuot = quot

naturalRem :: Natural -> Natural -> Natural
naturalRem = rem

naturalAnd :: Natural -> Natural -> Natural
naturalAnd = (.&.)

naturalOr :: Natural -> Natural -> Natural
naturalOr = (.|.)

naturalXor :: Natural -> Natural -> Natural
naturalXor = xor

naturalGcd :: Natural -> Natural -> Natural
naturalGcd = gcd

naturalLcm :: Natural -> Natural -> Natural
naturalLcm = lcm

naturalNegate :: Natural -> Natural
naturalNegate = negate

naturalSignum :: Natural -> Natural
naturalSignum = signum

naturalSqr :: Natural -> Natural
naturalSqr n = n * n

naturalQuotRem :: Natural -> Natural -> (Natural, Natural)
naturalQuotRem = quotRem

naturalQuotRem# :: Natural -> Natural -> (# Natural, Natural #)
naturalQuotRem# a b = case quotRem a b of (q, r) -> (# q, r #)

naturalBit :: Word -> Natural
naturalBit i = bit (fromIntegral i)

naturalShiftL :: Natural -> Word -> Natural
naturalShiftL n i = shiftL n (fromIntegral i)

naturalShiftR :: Natural -> Word -> Natural
naturalShiftR n i = shiftR n (fromIntegral i)

naturalLog2 :: Natural -> Word
naturalLog2 n = if n <= 0 then 0 else naturalLogBase 2 n

naturalLogBaseWord :: Word -> Natural -> Word
naturalLogBaseWord b = naturalLogBase (fromIntegral b)

naturalToWord :: Natural -> Word
naturalToWord = fromIntegral

naturalFromWord :: Word -> Natural
naturalFromWord = fromIntegral

naturalBit# :: Word -> Natural
naturalBit# i = bit (fromIntegral i)

naturalShiftL# :: Natural -> Word -> Natural
naturalShiftL# n i = shiftL n (fromIntegral i)

naturalShiftR# :: Natural -> Word -> Natural
naturalShiftR# n i = shiftR n (fromIntegral i)

naturalLog2# :: Natural -> Word
naturalLog2# n = if n <= 0 then 0 else naturalLogBase 2 n

naturalLogBaseWord# :: Word -> Natural -> Word
naturalLogBaseWord# b = naturalLogBase (fromIntegral b)

naturalToWord# :: Natural -> Word
naturalToWord# = fromIntegral

naturalFromWord# :: Word -> Natural
naturalFromWord# = fromIntegral

naturalTestBit :: Natural -> Word -> Bool
naturalTestBit n i = testBit n (fromIntegral i)

naturalTestBit# :: Natural -> Word -> Int
naturalTestBit# n i = b2i (testBit n (fromIntegral i))

naturalLogBase :: Natural -> Natural -> Word
-- the largest E with b ^ E <= n, by repeated squaring of the base
naturalLogBase b n = if n < 1 then 0 else fst (go b)
  where go p | p > n = (0, n)
             | otherwise = case go (p * p) of
                 (e, r) | r >= p -> (2 * e + 1, r `quot` p)
                        | otherwise -> (2 * e, r)

naturalLogBase# :: Natural -> Natural -> Word
naturalLogBase# = naturalLogBase

naturalIsPowerOf2# :: Natural -> (# (# #) | Word #)
naturalIsPowerOf2# n
  | n > 0 && n .&. (n - 1) == 0 = (# | naturalLog2 n #)
  | otherwise = (# (# #) | #)

naturalSizeInBase# :: Word -> Natural -> Word
naturalSizeInBase# b n = if n == 0 then 0 else naturalLogBaseWord b (abs n) + 1

naturalSub :: Natural -> Natural -> (# (# #) | Natural #)
naturalSub a b = if a < b then (# (# #) | #) else (# | a - b #)

naturalSubThrow :: Natural -> Natural -> Natural
naturalSubThrow = (-)

naturalSubUnsafe :: Natural -> Natural -> Natural
naturalSubUnsafe = (-)

naturalAndNot :: Natural -> Natural -> Natural
naturalAndNot a b = a `xor` (a .&. b)

naturalFromWord2# :: Word -> Word -> Natural
naturalFromWord2# h l = naturalFromWordList [h, l]

naturalFromWordList :: [Word] -> Natural
-- (the most significant word first)
naturalFromWordList = foldl (\acc w -> acc * (fromIntegral (maxBound :: Word) + 1) + fromIntegral w) 0

naturalToWordClamp :: Natural -> Word
naturalToWordClamp n = if n > fromIntegral (maxBound :: Word) then maxBound else fromIntegral n

naturalPopCount :: Natural -> Word
naturalPopCount n = fromIntegral (popCount n)

naturalSetBit :: Natural -> Word -> Natural
naturalSetBit n i = n .|. bit (fromIntegral i)

naturalClearBit :: Natural -> Word -> Natural
naturalClearBit n i = if testBit n (fromIntegral i) then n - bit (fromIntegral i) else n

naturalComplementBit :: Natural -> Word -> Natural
naturalComplementBit n i = n `xor` bit (fromIntegral i)

naturalToWordClamp# :: Natural -> Word
naturalToWordClamp# n = if n > fromIntegral (maxBound :: Word) then maxBound else fromIntegral n

naturalPopCount# :: Natural -> Word
naturalPopCount# n = fromIntegral (popCount n)

naturalSetBit# :: Natural -> Word -> Natural
naturalSetBit# n i = n .|. bit (fromIntegral i)

naturalClearBit# :: Natural -> Word -> Natural
naturalClearBit# n i = if testBit n (fromIntegral i) then n - bit (fromIntegral i) else n

naturalComplementBit# :: Natural -> Word -> Natural
naturalComplementBit# n i = n `xor` bit (fromIntegral i)

naturalToWordMaybe# :: Natural -> (# (# #) | Word #)
naturalToWordMaybe# n = if n > fromIntegral (maxBound :: Word) then (# (# #) | #) else (# | fromIntegral n #)

naturalEncodeDouble# :: Natural -> Int -> Double
naturalEncodeDouble# n e = encodeFloat (toInteger n) e

naturalEncodeFloat# :: Natural -> Int -> Float
naturalEncodeFloat# n e = encodeFloat (toInteger n) e

naturalPowMod :: Natural -> Natural -> Natural -> Natural
naturalPowMod b e m
  | m == 0 = throw DivideByZero
  | otherwise = go (b `rem` m) e (1 `rem` m)
  where go x n acc
          | n == 0 = acc
          | odd n = go (x * x `rem` m) (n `quot` 2) (acc * x `rem` m)
          | otherwise = go (x * x `rem` m) (n `quot` 2) acc
