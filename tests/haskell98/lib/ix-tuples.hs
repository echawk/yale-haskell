-- Ix of tuples: instances in the Prelude up to five components, built at run
-- time for larger ones (YHS-6.1).
import Data.Array
import Data.Ix
import Control.Exception
main = do
  let a = listArray ((0,0),(2,3)) [1..] :: Array (Int,Int) Int
  print a
  print [a ! (i,j) | j <- [0..3], i <- [0..2]]
  print (range ((0,'a',False),(1,'c',True)))
  print (index ((0,'a',False),(1,'c',True)) (1,'b',True), rangeSize ((0,'a',False),(1,'c',True)), rangeSize ((0,3),(5,2::Int)) , rangeSize ((5,3),(0,1::Int)))
  print (inRange ((0,0,0,0),(1,2,3,4)) (1,2,3,5::Int), index ((0,0,0,0,1),(1,2,3,4,5::Integer)) (1,1,1,1,3))
  print (length (range ((0,0,0,0,0,0),(1,1,1,1,1,1))))
  r <- try (evaluate (a ! (3,0))) :: IO (Either SomeException Int)
  putStrLn (either (const "error") show r)
  print (accumArray (+) 0 ((0,0),(1,1)) [((x `mod` 2, x `mod` 2),x) | x <- [1..10]] :: Array (Int,Int) Int)
  print (rangeSize (3,1::Int), rangeSize ('a','z'), rangeSize (2,10^20 `div` 10^18 :: Integer))
