-- gcd and lcm at Int, Integer, the sized types and a type of a program's own,
-- whose Integral instance has no gcd to give.
import Data.Int
import Data.Ratio
import Data.Word

newtype Mine = Mine Int deriving (Eq, Ord, Show)
instance Num Mine where
  Mine a + Mine b = Mine (a + b)
  Mine a * Mine b = Mine (a * b)
  abs (Mine a) = Mine (abs a)
  signum (Mine a) = Mine (signum a)
  negate (Mine a) = Mine (negate a)
  fromInteger = Mine . fromInteger
instance Enum Mine where { toEnum = Mine; fromEnum (Mine a) = a }
instance Real Mine where toRational (Mine a) = toRational a
instance Integral Mine where
  quotRem (Mine a) (Mine b) = let (q, r) = quotRem a b in (Mine q, Mine r)
  toInteger (Mine a) = toInteger a

pairs :: Num a => [(a, a)]
pairs = [(0, 0), (0, 5), (12, 18), (17, 5), (10, 75), (7, 7), (64, 48)]

table :: Integral a => a -> [(Integer, Integer)]
table ty = [ (toInteger (gcd x y), toInteger (lcm x y)) | (x, y) <- pairs, let _ = x `asTypeOf` ty ]

main :: IO ()
main = do
  print (table (0 :: Int))
  print (all (== table (0 :: Int))
          [ table (0 :: Integer), table (0 :: Mine), table (0 :: Word8), table (0 :: Word64)
          , table (0 :: Int16), table (0 :: Int64) ])
  print (gcd (-12) 18 :: Int, gcd 12 (-18) :: Integer, lcm (-4) 6 :: Int, gcd (-12) (-18) :: Int64)
  print (gcd (2 ^ 70 * 9) (2 ^ 65 * 15) :: Integer, lcm (2 ^ 70) 3 :: Integer)
  print (foldr1 (+) [1 % n | n <- [1 .. 30 :: Integer]], (6 % 4 :: Ratio Int) * (-2 % 9), 3 % (-6) :: Rational)
