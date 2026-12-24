-- Many small syntax extensions together.
{-# LANGUAGE LambdaCase, MultiWayIf, ParallelListComp, MonadComprehensions, BlockArguments, BinaryLiterals, HexFloatLiterals, UnicodeSyntax, TupleSections, EmptyCase, EmptyDataDeriving, NumericUnderscores, StandaloneDeriving, DerivingVia, DefaultSignatures, LinearTypes, NPlusKPatterns, PatternSynonyms, ViewPatterns, ApplicativeDo, RecursiveDo, ImplicitParams, OverloadedLabels, DataKinds, FunctionalDependencies, UnboxedTuples, MagicHash, CApiFFI, NondecreasingIndentation, NamedFieldPuns #-}
module Main where
import Data.Function (on, (&))
import Data.Monoid (Sum(..))
import Control.Monad.Fix
import GHC.Exts (Int(I#), (+#))
import Data.IORef
data Void' deriving (Show, Eq, Ord)
absurd' :: Void' -> a
absurd' v = case v of {}
newtype Score = Score Int deriving (Semigroup, Monoid) via (Sum Int) deriving stock (Show)
pattern Pair :: a -> b -> (a, b)
pattern Pair x y = (x, y)
{-# COMPLETE Pair #-}
pattern Head x <- (x : _)
swap' (Pair a b) = Pair b a
lin :: a %1 -> a
lin x = x
fac 0 = 1
fac (n + 1) = (n + 1) * fac n
two = \cases { 0 _ -> "zero"; _ y | y > 3 -> "big" | otherwise -> "small" }
add# :: Int -> Int -> Int
add# (I# a) (I# b) = I# (a +# b)
data Rose = Rose Int [Rose]
main = do
  print [ (x, y) | x <- [1 .. 3] | y <- "abc" ]
  print [ x + y | x <- Just 1, y <- Just 2 ]
  when' True do putStrLn "block"
  print (0b1010_1010, 0x1.8p1, 0xff_ff, 1e3)
  print (Score 1 <> Score 2, swap' (1, 'c'), lin 3, fac 5)
  putStrLn (two 0 1 ++ two 1 5 ++ two 1 2)
  print (let { ?x = 5 } in implicit)
  xs <- mdo { r <- newIORef (take 3 ys); let { ys = 1 : map (* 2) ys }; readIORef r }
  print (xs, add# 2 3)
  print $ [3, 1, 2] & \case { Head h -> h; _ -> 0 }
  where when' c a = if c then a else pure ()
        implicit :: (?x :: Int) => Int
        implicit = ?x + 1
