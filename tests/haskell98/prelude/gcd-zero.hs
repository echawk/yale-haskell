-- gcd 0 0 is 0 (Haskell 2010 report, chapter 9), and lcm with a zero is 0.
main :: IO ()
main = do
  print (gcd 0 0 :: Int, gcd 0 0 :: Integer)
  print (gcd 0 (-6) :: Int, gcd (-6) 0 :: Integer, gcd (-4) 6 :: Int)
  print (lcm 0 0 :: Int, lcm 0 5 :: Integer, lcm (-4) 6 :: Int)
  print (foldr gcd 0 [], foldr gcd 0 [12, 18, 0 :: Int])
