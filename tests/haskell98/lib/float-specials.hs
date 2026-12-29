-- Infinities and NaN: decodeFloat, conversions, comparison, reading.
-- (realToFrac from Float to Double as GHC -O has it: an infinity stays one.)
import System.Environment
main :: IO ()
main = do
  m2
  m5
  m6

m2 :: IO ()
m2 = do
  n <- fmap length getArgs
  let x = 1e300 + fromIntegral n :: Double
  print (x*x, isInfinite (x*x))
  print (0/(0 * x), decodeFloat (0/0 :: Double), decodeFloat (1/0 :: Double), decodeFloat (1/0 :: Float))
  print (realToFrac (1/0 :: Double) :: Float, truncate (1e10::Double) :: Int, ceiling (-0.5 :: Double) :: Int)
  print (atan2 0 (-1) :: Double, isNegativeZero (-0.0 :: Double), -0.0 :: Double, negate 0 :: Double)

m5 :: IO ()
m5 = do
  n <- fmap (fromIntegral . length) getArgs :: IO Double
  let inf = 1/n; nan = 0/n; f = realToFrac inf :: Float
  print (toRational inf == 2^1024, toRational (-inf) == -(2^1024), toRational nan < 0)
  print (f, realToFrac (-inf) :: Float, realToFrac (1/realToFrac n :: Float) :: Double)
  print (floor inf == (2^1024 :: Integer), round (-inf) == (-(2^1024) :: Integer))
  print (significand inf, exponent inf, scaleFloat 3 inf, isNaN (scaleFloat 3 nan))
  print (show (atan2 n (-1)), inf - inf, max inf nan, nan == nan, compare nan nan, signum inf, abs (-inf), signum (-0.0 :: Double))
  print (sqrt inf, exp inf, exp (-inf), log inf, sin inf, atan inf, tanh inf, inf ** 0, 0 ** inf, sinh (-inf))
  print (read "1e400" :: Double, read "Infinity" :: Double, read "NaN" :: Double)
  print (minimum [nan, 1], [nan, 1] == [nan, 1], fromIntegral (2^70 :: Integer) :: Float)
  print (ceiling 1e10 :: Int, encodeFloat 1 5000 :: Double, encodeFloat 1 (-5000) :: Double, 5.0e-324 / 2 :: Double)

m6 :: IO ()
m6 = do
  let nan = 0/0 :: Double
  print (min nan 1, min 1 nan, max nan 1, max 1 nan, minimum [nan,1], minimum [1,nan], maximum [nan,1], maximum [1,nan])
  print (compare 1 nan, nan < 1, nan <= 1, nan > 1, nan >= 1, nan /= nan)
