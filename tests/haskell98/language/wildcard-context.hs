{-# LANGUAGE PartialTypeSignatures #-}
{-# OPTIONS_GHC -Wno-partial-type-signatures #-}
module Main where

f :: _ => a -> a -> String
f x y = show x ++ show (x == y)

g :: (Show a, _) => a -> a -> String
g x y = show x ++ show (x < y)

main :: IO ()
main = putStrLn (f 'a' 'b') >> putStrLn (g 1 2)
