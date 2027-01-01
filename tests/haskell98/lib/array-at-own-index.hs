{-# LANGUAGE MultiParamTypeClasses, FlexibleInstances, FlexibleContexts, TypeFamilies #-}
-- a program's own IArray and MArray instances for a coordinate type
module Main where
import qualified Data.Array.Base as AB
import Data.Array.Unboxed
import Data.Array.ST
import Control.Monad.ST
import Data.Ix

data C = C !Int !Int deriving (Eq, Ord, Show)
toP :: C -> Int
toP (C a b) = a * 1000 + b
fromP :: Int -> C
fromP n = C (n `div` 1000) (n `mod` 1000)
newtype Packed i = Packed (UArray i Int)
instance Ix C where
  range (C a b, C c d) = [C x y | x <- [a .. c], y <- [b .. d]]
  index (C a b, C c d) (C x y) = index ((a, b), (c, d)) (x, y)
  inRange (C a b, C c d) (C x y) = a <= x && x <= c && b <= y && y <= d

grid :: UArray C Char
grid = listArray (C 0 0, C 2 3) "abcdefghijkl"

class Container f where
  type Elt f
  build :: [Elt f] -> f
  toL :: f -> [Elt f]
instance Container (Packed Int) where
  type Elt (Packed Int) = C
  build xs = Packed (listArray (0, length xs - 1) (map toP xs))
  toL (Packed a) = map fromP (elems a)

flood :: UArray C Char -> C -> UArray C Bool
flood g s = runSTUArray $ do
  seen <- newArray (bounds g) False
  let go [] = pure ()
      go (c@(C x y) : r)
        | not (inRange (bounds g) c) = go r
        | otherwise = do
            b <- readArray seen c
            if b || g ! c == 'f' then go r else do
              writeArray seen c True
              go (C (x + 1) y : C (x - 1) y : C x (y + 1) : C x (y - 1) : r)
  go [s]
  pure seen

main :: IO ()
main = do
  print (grid ! C 1 2)
  print (toL (build [C 1 2, C 3 4] :: Packed Int))
  print (flood grid (C 0 0))
  print (amap succ grid)
  print (ixmap (0, 3) (C 1) grid :: UArray Int Char)
