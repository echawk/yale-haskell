-- UndecidableInstances: a superclass that an instance for every type meets.
{-# LANGUAGE FlexibleInstances, UndecidableInstances, FlexibleContexts #-}
module Main where
class Named a where
  name :: a -> String
instance Show a => Named a where
  name x = "<" ++ show x ++ ">"
class Named a => Greet a where
  greet :: a -> String
  greet x = "hi " ++ name x
instance Greet Int
instance Greet Bool where greet b = name b ++ "!"
instance Show a => Greet [a]
main = do
  putStrLn (greet (3 :: Int))
  putStrLn (greet True)
  putStrLn (greet "ab")
