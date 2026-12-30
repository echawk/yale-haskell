{-# LANGUAGE FlexibleContexts #-}
-- m and n have no arguments and no signature, but the constraints that they
-- need, Monad (ST s) and MArray (STArray s) Int (ST s), are instances: the
-- monomorphism restriction leaves them polymorphic in s
module Main where
import Control.Monad.ST
import Data.Array.ST
import Data.STRef

data Refs s = Refs (STArray s Int Int) (STRef s Int)

main :: IO ()
main = do
  print (runST m)
  print (runST n)
  where
    m = newSTRef (3 :: Int) >>= readSTRef
    n = do
      a <- newArray (0, 3) 7
      r <- newSTRef 0
      let refs = Refs a r
      x <- readArray a 2
      modifySTRef r (+ x)
      case refs of Refs _ r' -> readSTRef r'
