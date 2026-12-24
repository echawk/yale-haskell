{-# LANGUAGE NoImplicitPrelude #-}
module Main where
import System.IO (putStrLn, print)
import GHC.Base (Int)
import GHC.Num ((+))
map :: Int -> Int
map x = x + 1
main = print (map 1)
