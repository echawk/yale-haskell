{-# LANGUAGE TemplateHaskell #-}
-- modules that several processes compile: a cycle (X, Y), one whose code a
-- splice runs while this one is compiled, and some that wait for nothing
import C
import Power
import Table
import Tree
import X
import Y
import qualified Data.Map as M

main :: IO ()
main = do
  print ($(power 3) (2 :: Int), c, x, y 2)
  print (M.toList table, size (grow 4))
