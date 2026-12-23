{-# LANGUAGE MagicHash, UnboxedTuples #-}
-- GHC.PrimOpsNum: GHC.Exts' arithmetic on the sized integers, the carry
-- and two-word operations, and on Float# and Double#.  As in GHC.Exts, the
-- unboxed types are Int, Word, Float and Double: an IntN# is kept in range
-- by the operations that can leave it.
module GHC.PrimOpsNum (
    negateInt8#, timesInt8#, quotInt8#, remInt8#, quotRemInt8#,
    uncheckedShiftLInt8#, uncheckedShiftRAInt8#, uncheckedShiftRLInt8#,
    eqInt8#, geInt8#, gtInt8#, leInt8#, ltInt8#, neInt8#, timesWord8#,
    quotWord8#, remWord8#, andWord8#, orWord8#, xorWord8#, quotRemWord8#,
    notWord8#, eqWord8#, geWord8#, gtWord8#, leWord8#, ltWord8#, neWord8#,
    negateInt16#, timesInt16#, quotInt16#, remInt16#, quotRemInt16#,
    uncheckedShiftLInt16#, uncheckedShiftRAInt16#, uncheckedShiftRLInt16#,
    eqInt16#, geInt16#, gtInt16#, leInt16#, ltInt16#, neInt16#,
    timesWord16#, quotWord16#, remWord16#, andWord16#, orWord16#,
    xorWord16#, quotRemWord16#, notWord16#, eqWord16#, geWord16#, gtWord16#,
    leWord16#, ltWord16#, neWord16#, negateInt32#, timesInt32#, quotInt32#,
    remInt32#, quotRemInt32#, uncheckedShiftLInt32#, uncheckedShiftRAInt32#,
    uncheckedShiftRLInt32#, eqInt32#, geInt32#, gtInt32#, leInt32#,
    ltInt32#, neInt32#, timesWord32#, quotWord32#, remWord32#, andWord32#,
    orWord32#, xorWord32#, quotRemWord32#, notWord32#, eqWord32#, geWord32#,
    gtWord32#, leWord32#, ltWord32#, neWord32#, int8ToWord8#, word8ToInt8#,
    negateInt64#, subInt64#, timesInt64#, quotInt64#, remInt64#,
    uncheckedIShiftL64#, uncheckedIShiftRA64#, uncheckedIShiftRL64#,
    eqInt64#, geInt64#, gtInt64#, leInt64#, ltInt64#, neInt64#, plusWord64#,
    subWord64#, timesWord64#, quotWord64#, remWord64#, and64#, or64#,
    xor64#, quotWord#, remWord#, not64#, uncheckedShiftL64#, eqWord64#,
    geWord64#, gtWord64#, leWord64#, ltWord64#, neWord64#, timesInt2#,
    mulIntMayOflo#, quotRemInt#, addIntC#, subIntC#, addWordC#, subWordC#,
    quotRemWord#, quotRemWord2#, popCnt#, clz#, ctz#, byteSwap64#,
    byteSwap#, int2Float#, word2Float#, word2Double#, tanDouble#,
    asinDouble#, acosDouble#, atanDouble#, sinhDouble#, coshDouble#,
    tanhDouble#, asinhDouble#, acoshDouble#, atanhDouble#, fabsDouble#,
    expm1Double#, log1pDouble#, minDouble#, maxDouble#, fmaddDouble#,
    fmsubDouble#, fnmaddDouble#, fnmsubDouble#, expFloat#, sqrtFloat#,
    sinFloat#, cosFloat#, tanFloat#, asinFloat#, acosFloat#, atanFloat#,
    sinhFloat#, coshFloat#, tanhFloat#, asinhFloat#, acoshFloat#,
    atanhFloat#, logFloat#, fabsFloat#, expm1Float#, log1pFloat#, minFloat#,
    maxFloat#, fmaddFloat#, fmsubFloat#, fnmaddFloat#, fnmsubFloat#,
    minusFloat#, timesFloat#, divideFloat#, powerFloat#, negateFloat#,
    float2Int#, float2Double#, double2Float#, decodeDouble_Int64#,
    decodeFloat_Int#, decodeDouble_2Int#, castDoubleToWord64#,
    castWord64ToDouble#, castFloatToWord32#, castWord32ToFloat#
  ) where

import Data.Bits
import Data.Word (Word)
import GHC.Float (castDoubleToWord64, castWord64ToDouble, castFloatToWord32,
                  castWord32ToFloat, float2Double, double2Float)

b2i :: Bool -> Int
b2i b = if b then 1 else 0

intToInt8N, intToInt16N, intToInt32N :: Int -> Int
intToInt8N n = ((n + 128) .&. 255) - 128
intToInt16N n = ((n + 32768) .&. 65535) - 32768
intToInt32N n = ((n + 2147483648) .&. 4294967295) - 2147483648

wordToWord8N, wordToWord16N, wordToWord32N :: Word -> Word
wordToWord8N w = w .&. 255
wordToWord16N w = w .&. 65535
wordToWord32N w = w .&. 4294967295

-- x * y + z rounded once
fma :: RealFloat a => a -> a -> a -> a
fma x y z
  | any special [x, y, z] || exact == 0 = x * y + z
  | otherwise = fromRational exact
  where special v = isNaN v || isInfinite v
        exact = toRational x * toRational y + toRational z

-- exp x - 1 and log (1 + x), accurate near 0
expm1F, log1pF :: RealFloat a => a -> a
expm1F x
  | x == 0 || isNaN x || isInfinite x = if isInfinite x && x < 0 then -1 else x
  | abs x < 0.5 = let h = x / 2 in 2 * sinh h * exp h
  | otherwise = exp x - 1
log1pF x
  | x == 0 || isNaN x = x
  | u == 1 = x
  | isInfinite u = log u
  | otherwise = log u * x / (u - 1)
  where u = 1 + x

negateInt8# :: Int -> Int
negateInt8# a = intToInt8N (negate a)

timesInt8#, quotInt8#, remInt8# :: Int -> Int -> Int
timesInt8# a b = intToInt8N (a * b)
quotInt8# a b = intToInt8N (quot a b)
remInt8# = rem

quotRemInt8# :: Int -> Int -> (# Int, Int #)
quotRemInt8# a b = (# intToInt8N (quot a b), rem a b #)

uncheckedShiftLInt8#, uncheckedShiftRAInt8#, uncheckedShiftRLInt8# :: Int -> Int -> Int
uncheckedShiftLInt8# a n = intToInt8N (shiftL a n)
uncheckedShiftRAInt8# = shiftR
uncheckedShiftRLInt8# a n = intToInt8N (shiftR (a .&. 255) n)

eqInt8#, geInt8#, gtInt8#, leInt8#, ltInt8#, neInt8# :: Int -> Int -> Int
eqInt8# a b = b2i (a == b)
geInt8# a b = b2i (a >= b)
gtInt8# a b = b2i (a > b)
leInt8# a b = b2i (a <= b)
ltInt8# a b = b2i (a < b)
neInt8# a b = b2i (a /= b)

timesWord8#, quotWord8#, remWord8#, andWord8#, orWord8#, xorWord8# :: Word -> Word -> Word
timesWord8# a b = wordToWord8N (a * b)
quotWord8# = quot
remWord8# = rem
andWord8# = (.&.)
orWord8# = (.|.)
xorWord8# = xor

quotRemWord8# :: Word -> Word -> (# Word, Word #)
quotRemWord8# a b = (# quot a b, rem a b #)

notWord8# :: Word -> Word
notWord8# a = wordToWord8N (complement a)

eqWord8#, geWord8#, gtWord8#, leWord8#, ltWord8#, neWord8# :: Word -> Word -> Int
eqWord8# a b = b2i (a == b)
geWord8# a b = b2i (a >= b)
gtWord8# a b = b2i (a > b)
leWord8# a b = b2i (a <= b)
ltWord8# a b = b2i (a < b)
neWord8# a b = b2i (a /= b)

negateInt16# :: Int -> Int
negateInt16# a = intToInt16N (negate a)

timesInt16#, quotInt16#, remInt16# :: Int -> Int -> Int
timesInt16# a b = intToInt16N (a * b)
quotInt16# a b = intToInt16N (quot a b)
remInt16# = rem

quotRemInt16# :: Int -> Int -> (# Int, Int #)
quotRemInt16# a b = (# intToInt16N (quot a b), rem a b #)

uncheckedShiftLInt16#, uncheckedShiftRAInt16#, uncheckedShiftRLInt16# :: Int -> Int -> Int
uncheckedShiftLInt16# a n = intToInt16N (shiftL a n)
uncheckedShiftRAInt16# = shiftR
uncheckedShiftRLInt16# a n = intToInt16N (shiftR (a .&. 65535) n)

eqInt16#, geInt16#, gtInt16#, leInt16#, ltInt16#, neInt16# :: Int -> Int -> Int
eqInt16# a b = b2i (a == b)
geInt16# a b = b2i (a >= b)
gtInt16# a b = b2i (a > b)
leInt16# a b = b2i (a <= b)
ltInt16# a b = b2i (a < b)
neInt16# a b = b2i (a /= b)

timesWord16#, quotWord16#, remWord16#, andWord16#, orWord16#, xorWord16# :: Word -> Word -> Word
timesWord16# a b = wordToWord16N (a * b)
quotWord16# = quot
remWord16# = rem
andWord16# = (.&.)
orWord16# = (.|.)
xorWord16# = xor

quotRemWord16# :: Word -> Word -> (# Word, Word #)
quotRemWord16# a b = (# quot a b, rem a b #)

notWord16# :: Word -> Word
notWord16# a = wordToWord16N (complement a)

eqWord16#, geWord16#, gtWord16#, leWord16#, ltWord16#, neWord16# :: Word -> Word -> Int
eqWord16# a b = b2i (a == b)
geWord16# a b = b2i (a >= b)
gtWord16# a b = b2i (a > b)
leWord16# a b = b2i (a <= b)
ltWord16# a b = b2i (a < b)
neWord16# a b = b2i (a /= b)

negateInt32# :: Int -> Int
negateInt32# a = intToInt32N (negate a)

timesInt32#, quotInt32#, remInt32# :: Int -> Int -> Int
timesInt32# a b = intToInt32N (a * b)
quotInt32# a b = intToInt32N (quot a b)
remInt32# = rem

quotRemInt32# :: Int -> Int -> (# Int, Int #)
quotRemInt32# a b = (# intToInt32N (quot a b), rem a b #)

uncheckedShiftLInt32#, uncheckedShiftRAInt32#, uncheckedShiftRLInt32# :: Int -> Int -> Int
uncheckedShiftLInt32# a n = intToInt32N (shiftL a n)
uncheckedShiftRAInt32# = shiftR
uncheckedShiftRLInt32# a n = intToInt32N (shiftR (a .&. 4294967295) n)

eqInt32#, geInt32#, gtInt32#, leInt32#, ltInt32#, neInt32# :: Int -> Int -> Int
eqInt32# a b = b2i (a == b)
geInt32# a b = b2i (a >= b)
gtInt32# a b = b2i (a > b)
leInt32# a b = b2i (a <= b)
ltInt32# a b = b2i (a < b)
neInt32# a b = b2i (a /= b)

timesWord32#, quotWord32#, remWord32#, andWord32#, orWord32#, xorWord32# :: Word -> Word -> Word
timesWord32# a b = wordToWord32N (a * b)
quotWord32# = quot
remWord32# = rem
andWord32# = (.&.)
orWord32# = (.|.)
xorWord32# = xor

quotRemWord32# :: Word -> Word -> (# Word, Word #)
quotRemWord32# a b = (# quot a b, rem a b #)

notWord32# :: Word -> Word
notWord32# a = wordToWord32N (complement a)

eqWord32#, geWord32#, gtWord32#, leWord32#, ltWord32#, neWord32# :: Word -> Word -> Int
eqWord32# a b = b2i (a == b)
geWord32# a b = b2i (a >= b)
gtWord32# a b = b2i (a > b)
leWord32# a b = b2i (a <= b)
ltWord32# a b = b2i (a < b)
neWord32# a b = b2i (a /= b)

int8ToWord8# :: Int -> Word
int8ToWord8# n = fromIntegral (n .&. 255)

word8ToInt8# :: Word -> Int
word8ToInt8# w = intToInt8N (fromIntegral w)

negateInt64# :: Int -> Int
negateInt64# = negate

subInt64#, timesInt64#, quotInt64#, remInt64# :: Int -> Int -> Int
subInt64# = (-)
timesInt64# = (*)
quotInt64# = quot
remInt64# = rem

uncheckedIShiftL64#, uncheckedIShiftRA64#, uncheckedIShiftRL64# :: Int -> Int -> Int
uncheckedIShiftL64# = shiftL
uncheckedIShiftRA64# = shiftR
-- (of the 64-bit two's complement word, as GHC's)
uncheckedIShiftRL64# a n = if a >= 0 then shiftR a n else fromIntegral (shiftR (fromIntegral a :: Word) n)

eqInt64#, geInt64#, gtInt64#, leInt64#, ltInt64#, neInt64# :: Int -> Int -> Int
eqInt64# a b = b2i (a == b)
geInt64# a b = b2i (a >= b)
gtInt64# a b = b2i (a > b)
leInt64# a b = b2i (a <= b)
ltInt64# a b = b2i (a < b)
neInt64# a b = b2i (a /= b)

plusWord64#, subWord64#, timesWord64#, quotWord64#, remWord64#, and64#, or64#, xor64#, quotWord#, remWord# :: Word -> Word -> Word
plusWord64# = (+)
subWord64# = (-)
timesWord64# = (*)
quotWord64# = quot
remWord64# = rem
and64# = (.&.)
or64# = (.|.)
xor64# = xor
quotWord# = quot
remWord# = rem

not64# :: Word -> Word
not64# = complement

uncheckedShiftL64# :: Word -> Int -> Word
uncheckedShiftL64# = shiftL

eqWord64#, geWord64#, gtWord64#, leWord64#, ltWord64#, neWord64# :: Word -> Word -> Int
eqWord64# a b = b2i (a == b)
geWord64# a b = b2i (a >= b)
gtWord64# a b = b2i (a > b)
leWord64# a b = b2i (a <= b)
ltWord64# a b = b2i (a < b)
neWord64# a b = b2i (a /= b)

timesInt2# :: Int -> Int -> (# Int, Int, Int #)
-- the product in two Int digits, and whether the low one is not enough
timesInt2# a b =
  let p = toInteger a * toInteger b
      lo = fromInteger p :: Int
      base = 2 * (toInteger (maxBound :: Int) + 1)
      hi = fromInteger (p `div` base) :: Int
  in (# b2i (toInteger lo /= p), hi, lo #)

mulIntMayOflo# :: Int -> Int -> Int
mulIntMayOflo# a b = b2i (toInteger (a * b) /= toInteger a * toInteger b)

quotRemInt# :: Int -> Int -> (# Int, Int #)
quotRemInt# a b = (# quot a b, rem a b #)

addIntC#, subIntC# :: Int -> Int -> (# Int, Int #)
addIntC# a b = let r = a + b in (# r, b2i (toInteger r /= toInteger a + toInteger b) #)
subIntC# a b = let r = a - b in (# r, b2i (toInteger r /= toInteger a - toInteger b) #)

addWordC#, subWordC# :: Word -> Word -> (# Word, Int #)
addWordC# a b = let r = a + b in (# r, b2i (r < a) #)
subWordC# a b = (# a - b, b2i (a < b) #)

quotRemWord# :: Word -> Word -> (# Word, Word #)
quotRemWord# a b = (# quot a b, rem a b #)

quotRemWord2# :: Word -> Word -> Word -> (# Word, Word #)
quotRemWord2# hi lo d =
  let (q, r) = (toInteger hi * (toInteger (maxBound :: Word) + 1) + toInteger lo) `quotRem` toInteger d
  in (# fromInteger q, fromInteger r #)

popCnt#, clz#, ctz#, byteSwap64#, byteSwap# :: Word -> Word
popCnt# w = fromIntegral (popCount w)
clz# w = fromIntegral (countLeadingZeros w)
ctz# w = fromIntegral (countTrailingZeros w)
byteSwap# w = sum [((w `shiftR` (8 * k)) .&. 255) `shiftL` (56 - 8 * k) | k <- [0 .. 7]]
byteSwap64# = byteSwap#

int2Float# :: Int -> Float
int2Float# = fromIntegral

word2Float# :: Word -> Float
word2Float# = fromIntegral

word2Double# :: Word -> Double
word2Double# = fromIntegral

tanDouble#, asinDouble#, acosDouble#, atanDouble#, sinhDouble#, coshDouble#, tanhDouble#, asinhDouble#, acoshDouble#, atanhDouble# :: Double -> Double
tanDouble# = tan
asinDouble# = asin
acosDouble# = acos
atanDouble# = atan
sinhDouble# = sinh
coshDouble# = cosh
tanhDouble# = tanh
asinhDouble# = asinh
acoshDouble# = acosh
atanhDouble# = atanh

fabsDouble#, expm1Double#, log1pDouble# :: Double -> Double
fabsDouble# = abs
expm1Double# = expm1F
log1pDouble# = log1pF

minDouble#, maxDouble# :: Double -> Double -> Double
-- (a NaN is the answer if either is one)
minDouble# a b = if isNaN a || a < b || (a == b && isNegativeZero a) then a else b
maxDouble# a b = if isNaN a || a > b || (a == b && isNegativeZero b) then a else b

fmaddDouble#, fmsubDouble#, fnmaddDouble#, fnmsubDouble# :: Double -> Double -> Double -> Double
fmaddDouble# = fma
fmsubDouble# x y z = fma x y (negate z)
fnmaddDouble# x y z = fma (negate x) y z
fnmsubDouble# x y z = fma (negate x) y (negate z)

expFloat#, sqrtFloat#, sinFloat#, cosFloat#, tanFloat#, asinFloat#, acosFloat#, atanFloat#, sinhFloat#, coshFloat#, tanhFloat#, asinhFloat#, acoshFloat#, atanhFloat#, logFloat# :: Float -> Float
expFloat# = exp
sqrtFloat# = sqrt
sinFloat# = sin
cosFloat# = cos
tanFloat# = tan
asinFloat# = asin
acosFloat# = acos
atanFloat# = atan
sinhFloat# = sinh
coshFloat# = cosh
tanhFloat# = tanh
asinhFloat# = asinh
acoshFloat# = acosh
atanhFloat# = atanh
logFloat# = log

fabsFloat#, expm1Float#, log1pFloat# :: Float -> Float
fabsFloat# = abs
expm1Float# = expm1F
log1pFloat# = log1pF

minFloat#, maxFloat# :: Float -> Float -> Float
-- (a NaN is the answer if either is one)
minFloat# a b = if isNaN a || a < b || (a == b && isNegativeZero a) then a else b
maxFloat# a b = if isNaN a || a > b || (a == b && isNegativeZero b) then a else b

fmaddFloat#, fmsubFloat#, fnmaddFloat#, fnmsubFloat# :: Float -> Float -> Float -> Float
fmaddFloat# = fma
fmsubFloat# x y z = fma x y (negate z)
fnmaddFloat# x y z = fma (negate x) y z
fnmsubFloat# x y z = fma (negate x) y (negate z)

minusFloat#, timesFloat#, divideFloat#, powerFloat# :: Float -> Float -> Float
minusFloat# = (-)
timesFloat# = (*)
divideFloat# = (/)
powerFloat# = (**)

negateFloat# :: Float -> Float
negateFloat# = negate

float2Int# :: Float -> Int
float2Int# = truncate

float2Double# :: Float -> Double
float2Double# = float2Double

double2Float# :: Double -> Float
double2Float# = double2Float

decodeDouble_Int64# :: Double -> (# Int, Int #)
decodeDouble_Int64# x = case decodeFloat x of (m, e) -> (# fromInteger m, e #)

decodeFloat_Int# :: Float -> (# Int, Int #)
decodeFloat_Int# x = case decodeFloat x of (m, e) -> (# fromInteger m, e #)

decodeDouble_2Int# :: Double -> (# Int, Word, Word, Int #)
decodeDouble_2Int# x = case decodeFloat x of
  (m, e) -> let (h, l) = abs m `divMod` 4294967296
            in (# if m < 0 then -1 else 1, fromInteger h, fromInteger l, e #)

castDoubleToWord64# :: Double -> Word
castDoubleToWord64# x = fromIntegral (castDoubleToWord64 x)

castWord64ToDouble# :: Word -> Double
castWord64ToDouble# w = castWord64ToDouble (fromIntegral w)

castFloatToWord32# :: Float -> Word
castFloatToWord32# x = fromIntegral (castFloatToWord32 x)

castWord32ToFloat# :: Word -> Float
castWord32ToFloat# w = castWord32ToFloat (fromIntegral w)
