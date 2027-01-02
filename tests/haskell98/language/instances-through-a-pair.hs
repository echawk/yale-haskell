{-# LANGUAGE UndecidableInstances #-}
module Main where
class C a where c :: a -> Int
class D a where d :: a -> Int
instance {-# OVERLAPPABLE #-} D (x, Bool) => C x where c x = 1 + length (show (d (x, True)))
instance (C x, E y) => D (x, y) where d (x, y) = e y
class E a where e :: a -> Int
instance E Bool where e = fromEnum
instance C () where c _ = 0
main = print (c 'a', c (), c [()], d ((), True))
