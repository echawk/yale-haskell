{-# LANGUAGE TypeFamilies, UndecidableInstances #-}
-- Instances whose context makes two variables equal and constrains both:
-- one dictionary, for the callers too (GHC's indexed-types/T2985).
module Main where

newtype C a b = C (a, b) deriving (Eq, Show)

instance (Num a, Num b, a ~ b) => Num (C a b) where
  C (x, y) + C (u, v) = C (x + u, y + v)
  C (x, y) * C (u, v) = C (x * u - y * v, x * v + y * u)
  negate (C (x, y)) = C (negate x, negate y)
  abs = id
  signum = id
  fromInteger n = C (fromInteger n, 0)

class Describe t where
  describe :: t -> String

instance (Show a, b ~ a, Show b, Ord a, Num b) => Describe (Either a b) where
  describe (Left a) = "left " ++ show (a + 1) ++ (if a > 1 then "!" else "")
  describe (Right b) = "right " ++ show (max b 2)

instance (a ~ Int, Show a) => Describe [a] where
  describe xs = show (sum xs)

both :: (Num a, Show a, Num b, Show b, a ~ b) => a -> b -> String
both x y = show (x + y)

twice :: Num n => n -> n
twice n = n * n + 1

main :: IO ()
main = do
  print (C (1, 1) * C (2, 2) :: C Integer Integer)
  print (twice (C (0, 1)) :: C Double Double)
  putStrLn (describe (Left 3 :: Either Int Int))
  putStrLn (describe (Right 1.5 :: Either Double Double))
  putStrLn (describe [1, 2, 3])
  putStrLn (both 1 2.5)
