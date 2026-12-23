module Main where

area :: Double -> Double -> Double
area w h = w * h

main :: IO ()
main = putStrLn ("Area: " ++ area 2 3)
