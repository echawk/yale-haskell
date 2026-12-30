-- GADT syntax with foralls and records, data types with kinds, subscript letters
module Main where
newtype N a b where
  MkN :: forall b a. { unN :: Either a b } -> N a b
data T1
data T4 a :: * -> *
data T5 where
x₁ :: Int
x₁ = 3
main = print (unN (MkN (Left 1 :: Either Int Int))) >> print x₁
