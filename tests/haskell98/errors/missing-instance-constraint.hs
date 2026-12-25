{-# LANGUAGE ConstraintKinds, GADTs #-}
module Main where

data D c where D :: c => D c

data T = T

use :: D (Show a) -> a -> String
use D x = show x

main :: IO ()
main = putStrLn (use D T)
