-- A derived instance whose field has no instance of the class: which field,
-- of which type, and what would help.
module Main where
data F = F (Int -> Int)
data B = B F
  deriving Show
data D = D { x :: F }
  deriving (Eq, Ord)
main = print 1
data G a = G Int [Maybe F] | H { gx :: Int, gy :: a -> F } deriving Eq
data I a = I a (IO a) deriving Ord
newtype J = J (Int -> Int) deriving Show
