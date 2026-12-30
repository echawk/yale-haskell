-- a superclass's equality or functional dependency decides a type
{-# LANGUAGE TypeFamilies, MultiParamTypeClasses, FunctionalDependencies, FlexibleContexts, FlexibleInstances #-}
module Main where
class C1 a b | b -> a where { c1 :: b -> a }
class C1 a b => C2 a b where { foo :: b -> (b, a) }
data B = B deriving Show
instance C1 Int B where c1 _ = 7
instance C2 Int B where foo b = (b, c1 b)
class a ~ Int => D a where { d :: a -> String }
instance D Int where d = show
class D a => E a
instance E Int
unE :: E a => a -> String
unE = d
class (There a ~ b, BackAgain b ~ a) => Foo a b where
     type There a
     type BackAgain b
     there :: a -> b
     back :: b -> a
     tickle :: b -> b
instance Foo Char Int where
     type There Char = Int
     type BackAgain Int = Char
     there = fromEnum
     back = toEnum
     tickle = (+1)
test :: Foo a b => a -> a
test x = back (tickle (there x))
main = do
  print (foo B)
  putStrLn (unE (read "42"))
  putStrLn (d 5)
  print (test 'F')
