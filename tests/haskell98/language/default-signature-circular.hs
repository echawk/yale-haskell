-- a default signature that says what the class's variable is, by way of itself
{-# LANGUAGE DefaultSignatures, TypeFamilies, UndecidableInstances #-}
module Main where
class C c where
  type E c
  ins :: E c -> c -> c
  default ins :: (c ~ [x], E c ~ x) => E c -> c -> c
  ins = (:)
  nm :: c -> E c -> Int
  default nm :: (c ~ [E c], Eq (E c)) => c -> E c -> Int
  nm c e = length (filter (== e) c)
instance C [Int] where type E [Int] = Int
instance C [Char] where type E [Char] = Char
main = print (ins (3 :: Int) [4 :: Int], ins 'a' "b", nm "abca" 'a', nm [1, 2 :: Int] 2)
