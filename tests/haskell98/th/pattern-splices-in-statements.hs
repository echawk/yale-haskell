{-# LANGUAGE TemplateHaskell #-}
module Main where
import PatSpliceGen
main = do
  $(p2) <- pure (1, 2)
  print (a + b)
  x <- $(expr)
  print x
  print =<< $(expr2)
  print ($(expr3) (Just 'c', True))
  print $(expr4)
  print ($(expr5) (Just "yes", ()))
  print [a * b | $(p2) <- [(1, 2), (3, 4)]]
