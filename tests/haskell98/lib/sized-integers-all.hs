-- Every operation of Data.Word's and Data.Int's types at the ends of their
-- ranges, beside the same computed with Integers and brought into range.
import Control.Exception
import Data.Bits
import Data.Int
import Data.Word
import System.IO.Unsafe (unsafePerformIO)

values :: (Integral a, FiniteBits a, Bounded a) => [a]
values = [ minBound, minBound + 1, maxBound, maxBound - 1, 0, 1, 2, 3, 7
         , fromInteger (-1), fromInteger (-2), fromInteger 0x5A5A5A5A5A5A5A5A
         , fromInteger 0x123456789ABCDEF0, fromInteger (2 ^ (62 :: Int))
         , fromInteger (2 ^ (31 :: Int)), fromInteger (2 ^ (31 :: Int) - 1) ]

-- N as a value of the type
wrap :: (Integral a, FiniteBits a) => a -> Integer -> Integer
wrap ty n
  | isSigned ty && m >= 2 ^ (b - 1) = m - 2 ^ b
  | otherwise = m
  where b = finiteBitSize ty
        m = n `mod` 2 ^ b

outcome :: Integral a => a -> String
outcome x = unsafePerformIO
  (fmap (show . toInteger) (evaluate x)
     `catch` \ e -> return (show (e :: ArithException)))

check :: (Integral a, FiniteBits a, Bounded a, Show a, Read a) => String -> a -> IO ()
check name ty = do
  let vs = values `asTypeOf` [ty]
      i = toInteger
      ok what good = if good then return () else putStrLn (name ++ ": " ++ what)
      two what f g = ok what (and [ i (f x y) == wrap ty (g (i x) (i y)) | x <- vs, y <- vs ])
      one what f g = ok what (and [ i (f x) == wrap ty (g (i x)) | x <- vs ])
      small = [0, 1, 5, 7, 8, 13, 31, 32, 33, 62, 63, 64, 65, 100] :: [Int]
      b = finiteBitSize ty
      unsigned x = i x `mod` 2 ^ b
  two "+" (+) (+)
  two "-" (-) (-)
  two "*" (*) (*)
  two ".&." (.&.) (.&.)
  two ".|." (.|.) (.|.)
  two "xor" xor xor
  one "negate" negate negate
  one "abs" abs abs
  one "signum" signum signum
  one "complement" complement complement
  ok "compare" (and [ compare x y == compare (i x) (i y) | x <- vs, y <- vs ])
  ok "order" (and [ [x < y, x <= y, x > y, x >= y, x == y, x /= y]
                    == [i x < i y, i x <= i y, i x > i y, i x >= i y, i x == i y, i x /= i y]
                  | x <- vs, y <- vs ])
  ok "min, max" (and [ i (min x y) == min (i x) (i y) && i (max x y) == max (i x) (i y)
                     | x <- vs, y <- vs ])
  ok "shiftL" (and [ i (shiftL x n) == wrap ty (i x * 2 ^ n) | x <- vs, n <- small ])
  ok "shiftR" (and [ i (shiftR x n) == i x `div` 2 ^ n | x <- vs, n <- small ])
  ok "shift" (and [ shift x n == shiftL x n && shift x (negate n) == shiftR x n
                  | x <- vs, n <- small ])
  ok "shifts by constants"
     (and [ [x `shiftL` 1, x `shiftL` 7, x `shiftL` 70, x `shiftR` 1, x `shiftR` 7, x `shiftR` 70]
            == map (shiftL x) counts ++ map (shiftR x) counts | x <- vs ])
  ok "rotate" (and [ i (rotate x n) == wrap ty (let m = n `mod` b
                                                in unsigned x * 2 ^ m + unsigned x `div` 2 ^ (b - m))
                   | x <- vs, n <- small ++ map negate small ])
  ok "rotateL, rotateR"
     (and [ rotateL x 3 == rotate x 3 && rotateR x 3 == rotate x (b - 3) && rotateR (rotateL x 5) 5 == x
          | x <- vs ])
  ok "testBit, popCount"
     (and [ [ n | n <- [0 .. b + 1], testBit x n ] == [ n | n <- [0 .. b - 1], odd (unsigned x `div` 2 ^ n) ]
            && popCount x == length [ n | n <- [0 .. b - 1], testBit x n ] | x <- vs ])
  ok "bits" (and [ i (setBit x n) == i (x .|. bit n) && i (clearBit x n) == i (x .&. complement (bit n))
                 | x <- vs, n <- [0, 1, b - 1] ])
  ok "zeros" (map countLeadingZeros [0 `asTypeOf` ty, 1, fromInteger (-1)] == [b, b - 1, 0]
              && map countTrailingZeros [0 `asTypeOf` ty, 1, 8] == [b, 0, 3])
  ok "show, read" (and [ show x == show (i x) && read (show x) == x | x <- vs ])
  ok "fromIntegral" (and [ fromIntegral x == (fromInteger (i x) :: Int)
                           && fromIntegral x == (fromInteger (i x) :: Word64)
                           && fromIntegral x == (fromInteger (i x) :: Int32)
                           && fromIntegral x == (fromInteger (i x) :: Double) | x <- vs ])
  putStrLn (name ++ " " ++ unwords
    [ outcome (f x y) | f <- [quot, rem, div, mod]
                      , (x, y) <- [(maxBound `asTypeOf` ty, 7), (minBound, 7), (minBound, fromInteger (-1)), (5, 0)
                                  , (fromInteger (-7), 2), (7, fromInteger (-2))] ])
  where counts = [1, 7, 70] :: [Int]

main :: IO ()
main = do
  check "Word8" (0 :: Word8)
  check "Word16" (0 :: Word16)
  check "Word32" (0 :: Word32)
  check "Word64" (0 :: Word64)
  check "Word" (0 :: Word)
  check "Int8" (0 :: Int8)
  check "Int16" (0 :: Int16)
  check "Int32" (0 :: Int32)
  check "Int64" (0 :: Int64)
