-- The class of an instance head in parentheses of its own (bsc has one).
module Main where
class Shape a where
  area :: a -> Int
newtype Sq = Sq Int
instance (Shape) Sq where
  area (Sq n) = n * n
instance (Shape a) => (Shape) [a] where
  area = sum . map area
instance (Shape Bool) where
  area b = if b then 1 else 0
main :: IO ()
main = do
  print (area [Sq 2, Sq 3])
  print (area [True, False])
