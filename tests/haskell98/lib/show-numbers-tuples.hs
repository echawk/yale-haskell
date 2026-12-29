{-# LANGUAGE ScopedTypeVariables #-}
-- An Int's digits and a tuple's parts are shown by ordinary code, and a
-- Word becomes a Double without an Integer between (YHS-6.11).
import Control.Exception
import Data.Int
import Data.Word

data P = P (Int, Int) | (Int, Bool) :*: Integer deriving Show

main :: IO ()
main = do
  print [0, 1, 9, 10, 11, 99, 100, 101, -1, -9, -10, -100 :: Int]
  print [4611686018427387903, -4611686018427387904 :: Integer]
  print [2 ^ 62, 2 ^ 63, -(2 ^ 62), -(2 ^ 62) - 1, 2 ^ 100, -(10 ^ 30) :: Integer]
  print [minBound, maxBound :: Int8]
  print (minBound :: Int32, maxBound :: Int32, maxBound :: Word32, maxBound :: Word64)
  print (map (\n -> showsPrec n (-3 :: Int) "") [0, 6, 7, 11])
  print [(1 :: Int, 'a'), (-2, '\'')]
  print (1 :: Int, -2 :: Int, 3 :: Integer)
  print ((1 :: Int, 2 :: Int), [(3 :: Int, "four")], Just (5 :: Int, -6.5 :: Double), Left (7, 8) :: Either (Int, Int) ())
  print (1 :: Int, 2 :: Int, 3 :: Int, 4 :: Int, 5 :: Int)
  print (1 :: Int, 2 :: Int, 3 :: Int, 4 :: Int, 5 :: Int, 'f')
  print (1 :: Int, 2 :: Int, 3 :: Int, 4 :: Int, 5 :: Int, 'f', "g")
  print (1 :: Int, 2 :: Int, 3 :: Int, 4 :: Int, 5 :: Int, 'f', "g", [()])
  print [P (1, -1), (2, True) :*: (-3)]
  putStrLn (showsPrec 11 (1 :: Int, 2 :: Int) "!")
  putStrLn (take 3 (show (1 :: Int, undefined :: Int)))
  r <- try (evaluate (length (show (undefined :: (Int, Int)))))
  putStrLn (either (\(_ :: ErrorCall) -> "undefined") show r)
  print (map fromIntegral words64 :: [Double])
  print (map fromIntegral words64 :: [Float])
  print (map (realToFrac . (/ 3) . fromIntegral) words64 :: [Double])
  where
    words64 = [0, 5, 2 ^ 53 + 1, 2 ^ 62, 2 ^ 62 + 1, 2 ^ 63 - 1, 2 ^ 63, 2 ^ 63 + 1024,
               2 ^ 63 + 1025, 2 ^ 63 + 3072, maxBound - 1024, maxBound] :: [Word64]
