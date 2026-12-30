-- parallel branches of a monad comprehension are mzipped
{-# LANGUAGE MonadComprehensions, ParallelListComp, TransformListComp, RecordWildCards #-}
module Main where
import Control.Monad.Zip
import GHC.Exts (groupWith, sortWith, the)
data Rec = Rec {a :: Int, b :: Char} deriving (Show)
foo :: MonadZip m => m Int -> m Char -> m (Int, Char)
foo x y = [ (p, q) | p <- x | q <- y ]
main = do
  print (foo [1,2,3] "ab")
  print (foo (Just 3) (Just 'x'))
  print ([ (x, y, z) | x <- [1,2,3], x > 1 | y <- "abc" | z <- [True, False, True] ] :: [(Int, Char, Bool)])
