{-# LANGUAGE GADTs, NPlusKPatterns, ViewPatterns, OverloadedStrings #-}
-- Literal and n+k patterns under a constructor that brings their class (GHC's
-- gadt/gadt2).
import Data.String
data T = forall a. (Integral a, Show a) => T a
data P = forall a b. (Eq a, Num a, IsString b, Eq b) => P a b [a]
data G a where { G :: (Num b, Eq b) => b -> a -> G a; H :: Int -> G Int }
f :: T -> String
f (T 0) = "zero"
f (T (n + 5)) = "big " ++ show n
f (T n) = show n
g :: P -> Int
g (P 1 "x" _) = 1
g (P _ "y" (2 : 3 : _)) = 2
g (P 7 _ _) = 3
g _ = 4
h :: G a -> G a -> Int
h (G 1 _) (G 2 _) = 12
h (H 3) _ = 3
h (G ((+ 1) -> 10) _) _ = 10
h _ _ = 0
main = do
  mapM_ (putStrLn . f) [T (0 :: Int), T (7 :: Integer), T (3 :: Int)]
  print [g (P 1 "x" []), g (P 2.5 "y" [2, 3, 4]), g (P 7 "z" []), g (P (8 :: Int) "y" [2])]
  print [h (G 1 'c') (G 2.0 'd'), h (H 3) (H 4), h (G 9 ()) (G 1 ()), h (G 1 ()) (G 3 ())]
  let k = \t -> case t of { T 4 -> True; _ -> False }
  print (map k [T 4, T 5])
