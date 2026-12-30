import Control.Exception
import Data.Int
import Data.Word
import Numeric.Natural
import Data.Ratio
t :: (Integral a, Show a) => String -> a -> IO ()
t n x = do
  putStrLn n
  let g s v = do { r <- catch (evaluate (show v)) (\e -> return ("caught " ++ show (e :: SomeException))); putStrLn (s ++ " " ++ r) }
      z = x - x
  g "divMod" (divMod x z)
  g "quotRem" (quotRem x z)
  g "div" (div x z)
  g "mod" (mod x z)
  g "quot" (quot x z)
  g "rem" (rem x z)
main = do
  t "Int" (3 :: Int); t "Int8" (3 :: Int8); t "Int16" (3 :: Int16); t "Int32" (3 :: Int32); t "Int64" (3 :: Int64)
  t "Word8" (3 :: Word8); t "Word16" (3 :: Word16); t "Word32" (3 :: Word32); t "Word64" (3 :: Word64); t "Word" (3 :: Word)
  t "Integer" (3 :: Integer); t "Natural" (3 :: Natural)
  r <- catch (evaluate (show (3 % (0 :: Integer)))) (\e -> return ("caught " ++ show (e :: SomeException)))
  putStrLn r
  print (map (\f -> f minBound (-1)) [\a b -> snd (quotRem a b), \a b -> snd (divMod a b)] :: [Int8])
  r <- catch (evaluate (show (quotRem (minBound :: Int16) (-1)))) (\e -> return ("caught " ++ show (e :: SomeException)))
  r <- catch (evaluate (length r)) (\e -> return (length (show (e :: SomeException))))
  print r
  print (quotRem (-7 :: Int8) 2, divMod (-7 :: Int8) 2, quotRem (200 :: Word8) 7, divMod (maxBound :: Word64) 10, quotRem (minBound :: Int64) 10)
