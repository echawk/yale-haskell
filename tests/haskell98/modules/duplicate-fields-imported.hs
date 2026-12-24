{-# LANGUAGE OverloadedRecordDot, DuplicateRecordFields #-}
module Main where
import DupFieldsA
import DupFieldsB (Q(..), mkQ)
data Own k = Own { name :: k, inner :: P } deriving Show
main = do
  let p = P { name = "p", age = 3 }; q = mkQ 5
  print (p.name, q.name, q.sub.name, map (.age) [p, p])
  print (Own { name = 'c', inner = p }).inner.name
  print ((p :: P) { name = "z" })
  print (p { name = "y", age = 4 })
  print (q { size = 1 })
  let o = Own { name = [1,2], inner = p }
  print (sum o.name + length o.inner.name)
  print (o { inner = p { age = 100 } })
