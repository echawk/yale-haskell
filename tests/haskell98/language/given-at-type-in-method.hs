-- An instance context at a whole type (Sat [a]) is used in the methods and
-- the superclass, not the instance that would want Default a.
{-# LANGUAGE FlexibleInstances, FlexibleContexts, UndecidableInstances #-}
module Main where
class Sat a where dict :: a -> String
class Sat a => Data a where gg :: a -> String
instance (Sat [a], Data a) => Data [a] where
  gg [] = "[]"
  gg xs = dict xs ++ concatMap gg xs
class Default a where def :: a -> String
instance Default t => Sat t where dict x = "S" ++ def x
instance Default a => Default [a] where def xs = "L" ++ concatMap def xs
instance Default Int where def = show
instance Data Int where gg = dict
main = putStrLn (gg [1, 2 :: Int])
