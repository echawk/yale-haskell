-- !x = e with a signature for x is as polymorphic as it says
{-# LANGUAGE BangPatterns #-}
main = do
  let x :: Int
      !x = 3
  print x
  let y :: Integer
      !y = maxBound' + 1
      maxBound' = 7
  print (y * 2)
  let f :: Num a => a -> a
      !f = (+1)
  print (f 1.5, f (2::Int))
  print (g 3, g 0)
  let !(a, b) = (1, 2)
  print (a + b)
  where
    g :: Int -> [Int]
    g n | n > 0 = e
        | otherwise = map (+ length e) (replicate 2 k)
      where e :: [a]
            !e = []
            !k = n + 1
            !(p, q) = (n, n)
