module Main where
import qualified Data.Complex as C
import Data.Array (Array, (!), listArray)
data Complex = Int :+ Int deriving Show
infixl 6 :+
index = 3
data Ix = Ix deriving Show
main = do
  print (1 :+ 2, index, Ix, 1 C.:+ 2)
  print ((listArray (0, 2) "abc" :: Array Int Char) ! 1)
