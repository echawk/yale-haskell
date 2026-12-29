-- Shifts by a negative count are the exception Overflow; a negative literal in
-- a pattern is negate of the literal; acosh and atanh as base computes them;
-- infinities through float2Double and double2Float.
import Data.Bits
import Data.Word
import Data.Int
import Data.Complex
import Numeric.Natural
import Control.Exception
import GHC.Float (float2Double, double2Float)

test :: Show a => a -> IO ()
test a = print a `catch` \e -> putStrLn ("caught " ++ show (e :: ArithException))

data N = Negate N | FromInteger Integer deriving (Eq, Show)
instance Num N where
  negate = Negate
  fromInteger = FromInteger
  (+) = undefined; (*) = undefined; abs = undefined; signum = undefined

neg :: N -> String
neg (-2) = "negate 2"
neg 2 = "2"
neg _ = "other"

int :: Int -> Int
int (-1) = 10
int 0 = 20
int 1 = 30
int _ = 40

dbl :: Double -> Int
dbl (-1.5) = 1
dbl _ = 0

main :: IO ()
main = do
  let m = -1
  test ((42 :: Integer) `shiftR` m); test ((42 :: Integer) `shiftL` m)
  test ((42 :: Natural) `shiftR` m); test ((42 :: Natural) `shiftL` m)
  test ((42 :: Word) `shiftR` m); test ((42 :: Word8) `shiftL` m)
  test ((42 :: Int) `shiftR` m); test ((42 :: Int) `shiftL` (-1))
  test ((42 :: Int64) `shiftR` m); test ((42 :: Int16) `shiftL` m)
  print [(-77 :: Int) `shiftR` i | i <- [0, 1, 3, 70]]
  print ((-77 :: Int) `shiftR` 3, (5 :: Int) `shiftL` 4, (-5 :: Int) `shiftL` 4)
  print ((200 :: Word8) `shiftL` 1, (200 :: Word8) `shiftR` 3, (-100 :: Int8) `shiftR` 2)
  print ((maxBound :: Word64) `shiftL` 60, (maxBound :: Word64) `shiftR` 60, (minBound :: Int64) `shiftR` 62)
  print (shift (1 :: Int) (-1), shift (8 :: Integer) (-2), unsafeShiftR (100 :: Int) 2)
  putStrLn (neg (-2)); putStrLn (neg 2); putStrLn (neg (FromInteger (-2)))
  print (map int [-1, 0, 1, 2, -2], dbl (-1.5), dbl 1.5)
  print (acosh ((-1) :: Complex Double), acosh ((-1) :: Complex Float))
  print (atanh (0.5 :+ 0.25 :: Complex Double), acosh (2 :+ 1 :: Complex Double))
  let inf = 1 / 0 :: Float
  print (float2Double inf, double2Float 1.8e300, float2Double 1.5, double2Float (-0.1))
  print (map realToFrac [1.5, 0.5, -2.25 :: Float] :: [Double], map realToFrac [1.5, 0.1 :: Double] :: [Float])
