{-# LANGUAGE NoMonomorphismRestriction #-}
-- a pattern whose variables have signatures with contexts
module Main where
data R a = R { p1 :: a -> String, p2 :: a, p3 :: Int }
mkR :: (Show a, Num a) => a -> R a
mkR x = R (\y -> show (x + y)) (x * 2) 3
f1 :: forall a. (Show a, Num a) => a -> String
f2 :: forall b. (Show b, Num b) => b
R { p1 = f1, p2 = f2 } = mkR 5
inc, dec :: Num a => a -> a
(inc, dec) = ((+ 1), subtract 1)
lo, hi :: (Show a, Bounded a) => a -> String
[lo, hi] = [\x -> show (minBound `asTypeOf` x), \x -> show (maxBound `asTypeOf` x)]
main = do
  putStrLn (f1 (3 :: Int) ++ f1 2.5)
  print (f2 :: Double)
  print (inc 2 :: Int, dec 2.5 :: Double)
  putStrLn (lo True ++ hi 'c' ++ lo ())
  print (h 3)
 where
  h :: Int -> (Int, Double)
  h k = (a k, b 2) where
    a, b :: Num t => t -> t
    Just (a, b) = Just ((* 2), (* 3))
