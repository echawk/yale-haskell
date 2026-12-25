module Main where

import Data.Char (toUpperr, isDigit)
import Data.List (sortt, nub)
import Data.Maybe (Maybe (Nada), fromMayb)

main :: IO ()
main = print (map toUpperr (nub (sortt "abc")))
