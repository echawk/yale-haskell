-- The Haskell 98 Numeric library.
--
-- The definitions are in the Prelude's internal module PreludeNumeric
-- (the Report's libraries/code/Numeric.hs; see the notice there),
-- because the Prelude's Show and Read instances use them.

module Numeric(fromRat,
               showSigned, showIntAtBase,
               showInt, showOct, showHex,
               readSigned, readInt,
               readDec, readOct, readHex,
               floatToDigits,
               showEFloat, showFFloat, showGFloat, showFloat,
               readFloat, lexDigits, showBin, showHFloat,
               readBin, showFFloatAlt, showGFloatAlt, Floating(..)) where

import PreludeNumeric
import PreludeCore (Floating(..))

-- base's additions to the Report's module.

showBin :: Integral a => a -> ShowS
showBin = showIntAtBase 2 (\ d -> if d == 0 then '0' else '1')

-- C's %a: the binary digits after the first, four at a time.
showHFloat :: RealFloat a => a -> ShowS
showHFloat x
  | isNaN x                   = showString "NaN"
  | isInfinite x              = showString (if x < 0 then "-Infinity" else "Infinity")
  | x < 0 || isNegativeZero x = showChar '-' . digits (negate x)
  | otherwise                 = digits x
  where
    digits y
      | y == 0    = showString "0x0p+0"
      | otherwise = case floatToDigits 2 y of
          (d : ds, e) -> showString "0x" . shows d . fraction ds .
                         showChar 'p' . shows (e - 1)
    fraction ds
      | all (== 0) ds = id
      | otherwise     = showChar '.' . hex ds
    hex [] = id
    hex ds = showHex (foldl (\ n b -> 2 * n + b) 0 (take 4 (ds ++ [0, 0, 0]))) .
             hex (drop 4 ds)

readBin :: (Eq a, Num a) => ReadS a
readBin s = case span (`elem` "01") s of
  ("", _) -> []
  (ds, rest) -> [(foldl (\ n c -> 2 * n + (if c == '1' then 1 else 0)) 0 ds, rest)]

-- showFFloat and showGFloat, always with a decimal point
showFFloatAlt, showGFloatAlt :: RealFloat a => Maybe Int -> a -> ShowS
showFFloatAlt d x = showString (withPoint (showFFloat d x ""))
showGFloatAlt d x
  | x /= 0 && (ax < 0.1 || ax >= 10 ^ (7 :: Int)) = showEFloat d x
  | otherwise = showFFloatAlt d x
  where ax = abs x

withPoint :: String -> String
withPoint s
  | '.' `elem` s || any (`elem` "NI") s = s
  | otherwise = s ++ "."
