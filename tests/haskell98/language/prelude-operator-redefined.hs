-- a class with its own (*)
module Main where
import Prelude hiding ((*))
class Ring a where
  (*) :: a -> a -> a
  (*) a b = mult a b where mult x _ = x
instance Ring Int
main = print (2 * (3 :: Int))
