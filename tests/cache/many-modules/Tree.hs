module Tree (Tree (..), grow, size) where

data Tree = Leaf | Node Tree Tree

grow :: Int -> Tree
grow 0 = Leaf
grow n = Node (grow (n - 1)) (grow (n - 1))

size :: Tree -> Int
size Leaf = 1
size (Node l r) = size l + size r
