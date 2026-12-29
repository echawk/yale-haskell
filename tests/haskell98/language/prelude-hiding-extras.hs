-- import Prelude hiding (...) does not bring in the names that this Prelude
-- has beside base's: a program may define its own (YHS-6.1; nofib's
-- constraints defines :=).
import Prelude hiding (lookup)

infix 1 :=
infix 6 :+
data Assign = Int := Int deriving (Eq, Show)
data Complex = Int :+ Int deriving Show
data Assoc = Assoc deriving Show
newtype Ratio = Ratio (Int, Int) deriving Show

expm1, log1p :: Int -> Int
expm1 = subtract 1
log1p = (+ 1)

readPrec :: String
readPrec = "mine"

lookup :: [Assign] -> Int -> [Int]
lookup as x = [v | y := v <- as, y == x]

main :: IO ()
main = do
  print (lookup [1 := 2, 3 := 4, 1 := 5] 1)
  print (1 :+ 2, Assoc, Ratio (1, 2))
  print (expm1 3, log1p 3, readPrec)
