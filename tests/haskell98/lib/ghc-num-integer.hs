module Main where
import GHC.Num (integerGcde, integerGcd, integerLcm)
main :: IO ()
main = mapM_ print [ (a, b, integerGcde a b) | a <- [-12, -7, -1, 0, 1, 5, 12, 18, 240], b <- [-46, -7, -1, 0, 1, 5, 12, 46] ]
