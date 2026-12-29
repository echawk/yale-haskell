{-# LANGUAGE ScopedTypeVariables #-}
-- Control.Monad.ST.Lazy: actions run on demand, in order, once; and the
-- quotients that do not fit are the exception Overflow.
import Control.Exception (ArithException, catch)
import Control.Monad
import Control.Monad.ST.Lazy
import qualified Control.Monad.ST as Strict
import Data.Array.ST
import Data.Int
import qualified Data.STRef.Lazy
import qualified Data.STRef as S

count :: ST s [Int]
count = do
  r <- Data.STRef.Lazy.newSTRef 0
  let loop = do
        x <- Data.STRef.Lazy.readSTRef r
        Data.STRef.Lazy.writeSTRef r (x + 1)
        xs <- loop
        return (x : xs)
  loop

fibs :: [Integer]
fibs = runST (do
  a <- Data.STRef.Lazy.newSTRef 0
  b <- Data.STRef.Lazy.newSTRef 1
  let go = do
        x <- Data.STRef.Lazy.readSTRef a
        y <- Data.STRef.Lazy.readSTRef b
        Data.STRef.Lazy.writeSTRef a y
        Data.STRef.Lazy.writeSTRef b $! (x + y)
        (x :) <$> go
  go)

mk :: ST s (STArray s Int Int)
mk = newArray (0, 9) 1

arr :: Int
arr = runST (do
  m <- mk
  forM_ [1 .. 9] $ \i -> readArray m (i - 1) >>= writeArray m i . (* 2)
  readArray m 9)

mixed :: Int
mixed = Strict.runST (do
  r <- S.newSTRef 1
  forM_ [1 .. 3 :: Int] $ \_ -> lazyToStrictST (strictToLazyST (S.modifySTRef r (* 3)))
  S.readSTRef r)

main :: IO ()
main = do
  print (take 5 (runST count))
  print (fibs !! 50)
  print arr
  print mixed
  print (runST (return 1 >> undefined >> return 'x'))
  o ((minBound :: Int) `div` (-1))
  o ((minBound :: Int) `quot` opaque (-1))
  o ((minBound :: Int8) `div` (-1))
  o ((minBound :: Int32) `quot` (-1))
  o ((minBound :: Int64) `div` (-1))
  o ((minBound :: Int) `rem` opaque (-1))
  o ((minBound + 1 :: Int8) `div` (-1))
 where
  o :: Show a => a -> IO ()
  o x = print x `catch` \e -> print (e :: ArithException)
  opaque :: Int -> Int
  opaque n = length (replicate 3 'x') + n - 3
