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
               readFloat, lexDigits, showBin, showHFloat) where

import PreludeNumeric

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
