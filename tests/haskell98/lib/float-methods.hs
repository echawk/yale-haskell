-- The methods of RealFrac and RealFloat at Double and Float, which the host's
-- own arithmetic computes, at the edges: halves, signed zeros, whole numbers
-- past 2 ^ 53 and 2 ^ 62, denormal numbers, infinities and NaN.
import Data.Int
import Data.Word

doubles :: [Double]
doubles = [0, -0.0, 0.5, -0.5, 1.5, -1.5, 2.5, -2.5, 0.49999999999999994, 1, -1, 2.75, -2.75, 127.5,
           4503599627370495.5, -4503599627370495.5, 9007199254740993, 4.0e18, -4.0e18, 4.7e18, 9.3e18, 1.0e25, -1.0e25,
           1.7976931348623157e308, 2.2250738585072014e-308, 5.0e-324, -3.0e-310, 1 / 0, -1 / 0]

floats :: [Float]
floats = [0, -0.0, 0.5, -0.5, 1.5, -1.5, 2.5, -2.5, 0.49999997, 1, -1, 2.75, 8388607.5, 1.6777216e7, 5.0e18, -1.0e25,
          3.4028235e38, 1.1754944e-38, 1.0e-45, -1.0e-40, 1 / 0, -1 / 0]

rounded :: RealFrac a => a -> [Integer]
rounded x = [truncate x, round x, floor x, ceiling x]

small :: (RealFrac a, Integral b) => b -> a -> [b]
small ty x = [truncate x, round x, floor x, ceiling x] ++ [n | let (n, _) = properFraction x, n == n `asTypeOf` ty]

proper :: RealFrac a => a -> (Integer, a)
proper = properFraction

tests :: RealFloat a => a -> String
tests x = concat [if f then "1" else "0" | f <- [isNaN x, isInfinite x, isDenormalized x, isNegativeZero x]]

main :: IO ()
main = do
  let finite x = not (isInfinite x)
  mapM_ (\ x -> print (x, rounded x)) (filter finite doubles)
  mapM_ (\ x -> print (x, rounded x)) (filter finite floats)
  mapM_ (print . proper) (filter finite doubles)
  mapM_ (print . proper) (filter finite floats)
  print [small (0 :: Int) x | x <- doubles, abs x < 1.0e18]
  print [small (0 :: Word8) x | x <- doubles, abs x < 100]
  print [small (0 :: Int16) x | x <- floats, abs x < 100]
  print [small (0 :: Word64) x | x <- floats, x >= 0, x < 1.0e18]
  putStrLn (unwords (map tests (0 / 0 : doubles)))
  putStrLn (unwords (map tests (0 / 0 : floats)))
  print (map exponent doubles, map exponent floats)
  print (map significand doubles)
  print (map significand floats)
  print [scaleFloat k x | k <- [0, 1, -1, 3, 60, -60, 1000, -1000, 1100, -1100, 2100, -2100], x <- doubles]
  print [scaleFloat k x | k <- [0, 1, -1, 3, 60, -60, 126, -126, 150, -150, 300, -300], x <- floats]
  print (isNaN (scaleFloat 3 (0 / 0 :: Double)), isNaN (scaleFloat (-3) (0 / 0 :: Float)))
  print (map (\ x -> (sqrt x, x ^ 2, x ^ 3, x ^ (2 :: Int))) (filter (\ x -> abs x < 1.0e50) doubles))
