{-# LANGUAGE DuplicateRecordFields #-}
module Main where
import FieldsByName (V(MkV, x), W(MkW, z))
f :: V -> Int
f MkV { x = n } = n
main :: IO ()
main = do
  print (f (MkV 3 True))
  print ((MkV 3 True) { x = 4 } :: V)
  print ((MkW 'a' 5) { z = 6 })
