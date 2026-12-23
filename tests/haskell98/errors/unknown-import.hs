module Main where

import Data.List (sortt, nub)
import qualified Data.Map as M

main :: IO ()
main = print (M.lookupp 1 (M.fromList [(1,2)]))
