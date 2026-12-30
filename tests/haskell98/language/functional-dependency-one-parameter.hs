-- class A a | -> a has one instance, which says what an undecided type in it is
{-# LANGUAGE FunctionalDependencies, UndecidableInstances, FlexibleInstances #-}
module Main where
class A a | -> a where { nm :: a -> String }
instance A Int where nm x = "int " ++ show x
class B a b | a -> b where op :: a -> b -> String
instance A b => B Bool b where op a b = show a ++ nm b
f :: A a => a -> String
f x = nm x ++ "!"
main = putStrLn (op True (3 :: Int)) >> putStrLn (f 4) >> putStrLn (nm (read "5"))
