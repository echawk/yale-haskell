-- Ord of lists, tuples and derived types: compare looks at each part once
-- (deep would take 2^40 steps otherwise), and the other operations are as
-- GHC derives them, which NaN shows.  Expected output from GHC 9.4.7.
module Main where
import qualified Data.Map as M
import Data.List (sort)
data P = P Double Int | Q [Double] deriving (Eq, Ord, Show)
data R = R { r1 :: Double, r2 :: Double } deriving (Eq, Ord, Show)
newtype N = N [Double] deriving (Eq, Ord, Show)
data X = A | B Int | C String | D Int Double deriving (Eq, Ord, Show)
data E = E1 | E2 | E3 deriving (Eq, Ord, Show, Enum, Bounded)
nan = 0/0 :: Double
ops :: Ord a => a -> a -> [Bool]
ops a b = [a < b, a <= b, a > b, a >= b, a == b, max a b == a, min a b == a]
row n a b = putStrLn (n ++ " " ++ show (compare a b) ++ " " ++ show (ops a b))
-- counts comparisons: nested
newtype T = T [T]
instance Eq T where a == b = compare a b == EQ
instance Ord T where compare (T a) (T b) = compare a b
newtype U = U (U', Int)
data U' = Z | S U
instance Eq U where a == b = compare a b == EQ
instance Ord U where compare (U a) (U b) = if a < b then LT else if a == b then EQ else GT
instance Eq U' where a == b = compare a b == EQ
instance Ord U' where { compare Z Z = EQ; compare (S a) (S b) = compare a b; compare Z _ = LT; compare _ _ = GT }
deep :: Int -> T
deep 0 = T []
deep n = T [deep (n-1)]
main = do
  row "X" (D 1 nan) (D 1 nan); row "X1" A (B 1); row "X2" (C "a") (C "b")
  row "l" [nan] [nan]; row "l1" [1,nan] [1,nan]; row "l2" [1,nan] [1,2]; row "l3" [1] [1,nan]; row "l4" [nan,1] [nan,2]
  row "t" (nan,1) (nan,1); row "t1" (1,nan) (1,nan); row "t2" (nan,1) (1,2); row "t3" (1,2) (nan,2)
  row "3" (nan,1,1) (nan,1,1); row "31" (1,1,nan) (1,1,nan); row "4" (1,1,1,nan) (1,1,1,nan)
  row "P" (P nan 1) (P nan 1); row "P2" (P 1 1) (P nan 1); row "Q" (Q [nan]) (Q [nan]); row "PQ" (P nan 1) (Q [])
  row "R" (R nan 1) (R nan 1); row "R1" (R 1 nan) (R 1 nan); row "N" (N [nan]) (N [nan])
  row "M" (Just nan) (Just nan); row "E" (Left nan :: Either Double Int) (Left nan); row "MM" (Just [nan]) Nothing
  print (compare (undefinedTail 1) (undefinedTail (2::Int)), undefinedTail 1 < undefinedTail (2::Int))
  row "8" (1,1,1,1,1,1,1,nan) (1,1,1,1,1,1,1,nan); row "81" (1,1,1,1,nan,1,1,1) (1,1,1,1,1,1,1,1)
  print (sort [B 3, A, D 1 2, B 1, C "x", D 0 9, C "a", A], [minBound .. maxBound :: E], compare E1 E2, E3 > E1, maximum [E1,E3,E2], M.toList (M.fromList [(D 1 2,1),(A,2),(D 1 2,3)]))
  print (compare (deep 40) (deep 40), deep 40 == deep 40)
  where undefinedTail x = x : error "tail"
