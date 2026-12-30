{-# LANGUAGE PatternSynonyms #-}
module Main where
import PatFix
import qualified PatFix as Q
f (a :- b :- c) = (c, b, a)
g (a :+ b :+ c) = (c, b, a)
h (a :+ b :- c) = (a, b, c)
k (a :+ b `Sub` c) = (a, b, c)
main = do
  print (1 :+ 2 :+ 3, 1 :- 2 :- 3, 1 :+ 2 :- 3 :+ 4, 1 :+ 2 `Sub` 3)
  print (1 Q.:- 2 Q.:- 3)
  print (f (1 :- 2 :- 3), g (1 :+ 2 :+ 3), h (1 :+ 2 :- 3), k (1 :+ 2 `Sub` 3))
  print (V 1 `P2` V 2 `P2` V 3)
  print (case 1 :- 2 :- 3 of a Q.:- b Q.:- c -> a + b + c)
