{-# LANGUAGE ScopedTypeVariables, FlexibleContexts #-}
module Main where
import Data.Array.Unboxed
import Data.Array.ST
import Data.Array.Unsafe (unsafeFreeze, unsafeThaw)
import qualified Data.Array as A
import Control.Monad.ST
import Control.Monad
import Control.Exception
import Data.Word
import Data.Int

sieve :: Int -> UArray Int Bool
sieve n = runSTUArray $ do
  a <- newArray (2, n) True
  forM_ [2 .. n] $ \i -> do
    p <- readArray a i
    when (p && i * i <= n) $ forM_ [i * i, i * i + i .. n] $ \j -> writeArray a j False
  return a

sumAll :: (IArray a e, Ix i, Num e) => a i e -> e
sumAll = sum . elems

try' :: a -> IO ()
try' x = do
  r <- try (evaluate x)
  putStrLn (either (\(e :: SomeException) -> "error: " ++ takeWhile (/= '\n') (show e)) (const "fine") r)

main :: IO ()
main = do
  let u = listArray (0, 4) [3, 1, 4, 1, 5] :: UArray Int Int
      d = listArray ((0, 'a'), (1, 'c')) [0.5, 1 ..] :: UArray (Int, Char) Double
      b = array (1, 6) [(2, True), (5, True)] :: UArray Int Bool
      z = array (1, 3) [(2, 7)] :: UArray Int Word8
      c = array (1, 3) [] :: UArray Int Char
  print u
  print d
  print b
  print z
  print c
  print (Just u)
  print (u // [(1, 10), (3, 20)], u)
  print (accum (+) u [(0, 1), (0, 2), (4, 5)])
  print (accumArray (flip (:)) [] (0, 2) [(0, 'x'), (2, 'y'), (0, 'z')] :: A.Array Int String)
  print (accumArray (+) 0 (0, 3) [(i `mod` 4, i) | i <- [1 .. 100]] :: UArray Int Int)
  print (b // [(1, True), (2, False)])
  print (accum (/=) b [(1, True), (2, True), (2, True)])
  print (amap (* 2) u, amap even u, ixmap (1, 3) (subtract 1) u)
  print (u == u // [], u == u // [(0, 9)], compare u (u // [(4, 6)]), u < amap negate u)
  print (bounds d, indices d, elems d, assocs d)
  print (d ! (1, 'b'))
  print [i | (i, True) <- assocs (sieve 50)]
  print (sumAll u, sumAll d, sumAll (A.listArray (0, 2) [1, 2, 3 :: Integer]))
  print (read "array (0,2) [(0,1),(1,2),(2,3)]" :: UArray Int Int)
  -- strict in its elements, but for an Array's
  try' (listArray (0, 1) [1, undefined] :: UArray Int Int)
  try' (listArray (0, 1) [1, undefined] :: A.Array Int Int)
  try' (u // [(1, undefined)])
  try' (A.listArray (0, 1) [1, 2 :: Int] A.// [(1, undefined)])
  try' (accumArray (\_ x -> x) 0 (0, 1) [(0, undefined)] :: UArray Int Int)
  try' (accumArray (\_ x -> x) 0 (0, 1) [(0, undefined)] :: A.Array Int Int)
  try' (amap (1 `div`) (listArray (0, 1) [1, 0]) :: UArray Int Int)
  try' (listArray (0, 1) [1, 2, undefined] :: UArray Int Int)
  -- between the kinds of arrays
  print (runST (do { s <- thaw u :: ST s (STUArray s Int Int); writeArray s 0 99; freeze s }) :: UArray Int Int)
  print (runST (do { s <- thaw u :: ST s (STArray s Int Int); writeArray s 0 98; freeze s }) :: UArray Int Int)
  print (runST (do { s <- thaw u :: ST s (STUArray s Int Int); writeArray s 0 97; freeze s }) :: A.Array Int Int)
  print (runST (do { s <- thaw b :: ST s (STArray s Int Bool); writeArray s 1 undefined; writeArray s 1 True; freeze s }) :: A.Array Int Bool)
  print (runST (do { s <- unsafeThaw (A.listArray (0, 2) "abc") :: ST s (STUArray s Int Char); writeArray s 0 'z'; unsafeFreeze s }) :: UArray Int Char)
  print u
  let ar = A.listArray (0, 1) [1, undefined] :: A.Array Int Int
  try' (runST (do { s <- thaw ar :: ST s (STArray s Int Int); freeze s }) :: A.Array Int Int)
  try' (runST (do { s <- thaw ar :: ST s (STArray s Int Int); freeze s }) :: UArray Int Int)
  try' (runST (do { s <- thaw ar :: ST s (STUArray s Int Int); freeze s }) :: A.Array Int Int)
  print (listArray (0, 3) [-1, 127, 128, 300] :: UArray Int Int8)
  print (listArray (1, 0) [] :: UArray Int Int, (listArray (1, 0) [] :: UArray Int Int) == listArray (5, 2) [])
